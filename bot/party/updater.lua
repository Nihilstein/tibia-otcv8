--[[
  Online updates (independent of core: can download a fix even if core is broken).
  Flow: remote party/manifest.json -> if the version differs, download the changed files -> if all hashes match,
  back up + write -> write the manifest last -> every client reload()s when the on-disk version changes.
  Settings (optional): party/update.json  {"url": ".../bot/", "auto": true, "interval": 600}
  Sources: HTTP.get (corelib/http.lua:10), reload (game_bot/executor.lua:27), g_resources.* (cpp bindings).
]]

local P = Party
local U = {
  url = "https://raw.githubusercontent.com/Nihilstein/tibia-otcv8/main/bot/",
  auto = true,
  interval = 600, -- s, automatic check interval (0 = off)
  firstDelay = 5000, -- ms, first check after login
  lockTtl = 60, -- s, only one client downloads at a time
  state = "waiting",
  busy = false,
}
P.update = U

local MANIFEST, LOCK, HOLD, SETTINGS =
  "party/manifest.json", "party/update.lock", "party/update_hold.json", "party/update.json"
local BACKUP = "party/backup/"
local ABS = configDir .. "/"

------------------------------------------------------------ helpers
-- djb2, 32 bit (same as scripts/manifest.py)
function U.hash(s)
  local h = 5381
  for i = 1, #s do
    h = (h * 33 + s:byte(i)) % 4294967296
  end
  return h
end

local function exists(rel)
  return g_resources.fileExists(ABS .. rel)
end
local function read(rel)
  if not exists(rel) then
    return nil
  end
  local ok, s = pcall(g_resources.readFileContents, ABS .. rel)
  return ok and s or nil
end
local function readJson(rel)
  local s = read(rel)
  if not s then
    return nil
  end
  local ok, v = pcall(json.decode, s)
  return ok and type(v) == "table" and v or nil
end
local function ensureDir(rel)
  local dir = rel:match("^(.*)/[^/]+$")
  if dir and not g_resources.directoryExists(ABS .. dir) then
    g_resources.makeDir(ABS .. dir)
  end
end
local function write(rel, s)
  ensureDir(rel)
  return g_resources.writeFileContents(ABS .. rel, s)
end

-- only inside the config folder, expected extensions
function U.safePath(rel)
  return type(rel) == "string"
    and rel:match("^[%w_%-%./]+$") ~= nil
    and not rel:find("..", 1, true)
    and rel:sub(1, 1) ~= "/"
    and (rel:match("%.lua$") or rel:match("%.otui$") or rel:match("%.txt$")) ~= nil
end

local function me()
  local lp = g_game.getLocalPlayer()
  return lp and lp:getName() or "?"
end

local settings = readJson(SETTINGS)
if settings then
  for _, k in ipairs({ "url", "auto", "interval" }) do
    if settings[k] ~= nil then
      U[k] = settings[k]
    end
  end
end
if U.url:sub(-1) ~= "/" then
  U.url = U.url .. "/"
end

function U.localVersion()
  local m = readJson(MANIFEST)
  return m and m.version or "none"
end
U.booted = U.localVersion()

local listeners = {}
function U.onState(fn)
  table.insert(listeners, fn)
end
local function setState(s)
  U.state = s
  for _, fn in ipairs(listeners) do
    pcall(fn, s)
  end
end

local function lockBusy()
  local l = readJson(LOCK)
  return l ~= nil and l.by ~= me() and os.time() - (tonumber(l.at) or 0) < U.lockTtl
end
local function setLock(on)
  write(LOCK, json.encode({ by = me(), at = on and os.time() or 0 }))
end

local function finish(s)
  U.busy = false
  setLock(false)
  setState(s)
end

------------------------------------------------------------ apply
function U.apply()
  local job = U.pending
  if not job then
    return false
  end
  U.pending = nil
  local remote, files, old = job.remote, job.files, job.old
  -- backup: party/backup/<old version>/ (rollback uses this)
  local bdir = BACKUP .. tostring(old.version or "none"):gsub("[^%w%.%-]", "_") .. "/"
  local function backup(rel)
    local prev = read(rel)
    if prev then
      write(bdir .. rel, prev)
    end
  end
  for rel, data in pairs(files) do
    backup(rel)
    write(rel, data)
  end
  -- delete files no longer on the remote (listed in the old manifest)
  for rel in pairs(old.files or {}) do
    if not remote.files[rel] and U.safePath(rel) and exists(rel) then
      backup(rel)
      g_resources.deleteFile(ABS .. rel)
    end
  end
  local oldRaw = read(MANIFEST)
  if oldRaw then
    write(bdir .. "manifest.json", oldRaw)
    write(BACKUP .. "last.json", json.encode({ dir = bdir }))
  end
  write(MANIFEST, job.raw) -- last: the other clients reload when they see this
  finish("updated to " .. remote.version .. ", reloading")
  info("[Party] updated: " .. tostring(old.version) .. " -> " .. remote.version)
  return true
end

------------------------------------------------------------ address
-- The raw.githubusercontent branch URL stays ~5 min stale on the CDN and ignores the ?t= query.
-- First the branch's latest commit sha (api.github.com, ~60 s cache), then the sha URL (always fresh).
-- If the API is unreachable (60 requests/hour limit etc.) it falls back to the branch URL.
local function resolveBase(cb)
  local owner, repo, branch, path = U.url:match("^https://raw%.githubusercontent%.com/([^/]+)/([^/]+)/([^/]+)/(.*)$")
  if not owner then
    return cb(U.url)
  end
  HTTP.get("https://api.github.com/repos/" .. owner .. "/" .. repo .. "/git/ref/heads/" .. branch, function(data, err)
    local sha = not err and type(data) == "string" and data:match('"sha"%s*:%s*"(%x+)"')
    if not sha or #sha < 7 then
      return cb(U.url)
    end
    cb("https://raw.githubusercontent.com/" .. owner .. "/" .. repo .. "/" .. sha .. "/" .. path)
  end)
end

------------------------------------------------------------ download
local function download(remote, raw, force, base)
  local old = readJson(MANIFEST) or { files = {} }
  local queue = {}
  for rel, meta in pairs(remote.files) do
    if not U.safePath(rel) or type(meta) ~= "table" then
      return finish("error: invalid file path " .. tostring(rel))
    end
    local cur = read(rel)
    if not cur or U.hash(cur) ~= meta.h then
      table.insert(queue, rel)
    end
  end
  table.sort(queue)
  local got, i = {}, 0
  local function nextFile()
    i = i + 1
    local rel = queue[i]
    if not rel then
      U.pending = { remote = remote, raw = raw, files = got, old = old }
      if force or not isInFight() then
        return U.apply()
      end
      return finish("will apply after combat: " .. remote.version)
    end
    setState("downloading " .. i .. "/" .. #queue)
    HTTP.get(base .. rel .. "?v=" .. remote.files[rel].h, function(data, err)
      local ok, e = pcall(function()
        if err or type(data) ~= "string" then
          return finish("unreachable: " .. tostring(err))
        end
        if U.hash(data) ~= remote.files[rel].h or #data ~= remote.files[rel].n then
          return finish("corrupt download (" .. rel .. "), try again later")
        end
        got[rel] = data
        nextFile()
      end)
      if not ok then
        finish("error: " .. tostring(e))
      end
    end)
  end
  nextFile()
end

------------------------------------------------------------ check
-- force: pressed manually (lock/held version/combat are ignored)
function U.check(force)
  if U.busy then
    return false
  end
  if not force and lockBusy() then
    return false
  end
  U.busy = true
  U.lastCheck = now
  setLock(true)
  setState("checking")
  resolveBase(function(base)
    local ok0, e0 = pcall(U.fetchManifest, base, force)
    if not ok0 then
      finish("error: " .. tostring(e0))
    end
  end)
  return true
end

function U.fetchManifest(base, force)
  HTTP.get(base .. MANIFEST .. "?t=" .. os.time(), function(data, err)
    local ok, e = pcall(function()
      if err and tostring(err):find("404", 1, true) then
        return finish("not found (404): repository is private or the update is not published yet")
      end
      if err or type(data) ~= "string" or #data == 0 then
        return finish("unreachable: " .. tostring(err))
      end
      if data:sub(1, 3) == "404" then
        return finish("not found (404): repository is private or the URL is wrong")
      end
      local okj, remote = pcall(json.decode, data)
      if not okj or type(remote) ~= "table" or type(remote.files) ~= "table" or not remote.version then
        return finish("error: could not read the remote manifest")
      end
      U.remoteVersion = remote.version
      if remote.version == U.localVersion() then
        return finish("up to date")
      end
      local hold = readJson(HOLD)
      if hold and hold.skip == remote.version then
        if not force then
          return finish("rolled back, skipping " .. remote.version)
        end
        g_resources.deleteFile(ABS .. HOLD)
      end
      download(remote, data, force, base)
    end)
    if not ok then
      finish("error: " .. tostring(e))
    end
  end)
end

-- roll back the last update (from backup); don't auto-download that version again
function U.rollback()
  local last = readJson(BACKUP .. "last.json")
  local bdir = last and last.dir
  local bm = bdir and readJson(bdir .. "manifest.json")
  if not bm then
    setState("no backup")
    return false
  end
  local cur = readJson(MANIFEST) or { files = {} }
  for rel in pairs(cur.files or {}) do
    if U.safePath(rel) then
      local prev = read(bdir .. rel)
      if prev then
        write(rel, prev)
      elseif not (bm.files or {})[rel] and exists(rel) then
        g_resources.deleteFile(ABS .. rel) -- file added by the update
      end
    end
  end
  for rel in pairs(bm.files or {}) do -- file deleted by the update
    local prev = U.safePath(rel) and not exists(rel) and read(bdir .. rel)
    if prev then
      write(rel, prev)
    end
  end
  write(HOLD, json.encode({ skip = cur.version }))
  write(MANIFEST, read(bdir .. "manifest.json"))
  g_resources.deleteFile(ABS .. BACKUP .. "last.json")
  setState("rolled back -> " .. tostring(bm.version))
  return true
end

------------------------------------------------------------ scheduler
-- all clients: reload when the on-disk version changes (the files are in a shared folder)
local nextAuto = now + U.firstDelay
local nextDisk = now + 3000
macro(500, function()
  if U.reloading then
    return
  end
  if U.pending and not U.busy and not isInFight() then
    U.apply()
  end
  if U.auto and U.interval > 0 and now >= nextAuto then
    nextAuto = now + U.interval * 1000
    U.check(false)
  end
  if now >= nextDisk then
    nextDisk = now + 3000
    if U.localVersion() ~= U.booted then
      U.reloading = true
      reload()
    end
  end
end)

------------------------------------------------------------ panel
local label = UI.Label("")
label:setTextWrap(true)
local function show()
  label:setText("Version: " .. U.booted .. "\nUpdate: " .. U.state)
end
U.onState(show)
show()
UI.Button("Update (check now)", function()
  U.check(true)
end)
UI.Button("Roll back last update", function()
  U.rollback()
end)
UI.Separator()
