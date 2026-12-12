-- Sync: same PC -> files (no delay).
local P = Party
local cfg = P.cfg.sync
local S = { transport = "starting", seq = 0 }
P.Sync = S

local dir = P.dir .. "/" .. cfg.dirName
if not g_resources.directoryExists(dir) then
  g_resources.makeDir(dir)
end
local function fileOf(key)
  return dir .. "/" .. (key:gsub("[^%w]", "_")) .. ".json"
end

local lastBody, lastWrite, lastPayload = nil, 0, nil
S.transport = "file"

function S.ingest(key, data, via)
  if key == P.myKey or not P.byKey[key] or type(data) ~= "table" or type(data.s) ~= "table" then
    return
  end
  local p = P.peers[key]
  if not p then
    p = { key = key, seq = -1, at = 0 }
    P.peers[key] = p
  end
  if data.seq ~= p.seq or data.s.boot ~= (p.s and p.s.boot) then
    p.seq, p.s, p.at, p.via = data.seq, data.s, P.now(), via
    P.emit("peerState", key, p.s)
  end
end

-- Collect own state + write it to the file
P.every("sync.write", cfg.writeInterval, function(t)
  local me = P.me()
  local st = P.state
  st.n = P.myName
  st.id = me:getId()
  st.pos = P.copyPos(me:getPosition())
  st.dir = me:getDirection()
  st.hp = P.hpPercent(me)
  st.mp = P.manaPercent()
  P.emit("beforeWrite", st)
  local body = json.encode(st)
  if body == lastBody and t - lastWrite < cfg.heartbeat then
    return
  end
  lastBody, lastWrite = body, t
  S.seq = S.seq + 1
  lastPayload = '{"seq":' .. S.seq .. ',"wt":' .. os.time() .. ',"s":' .. body .. "}"
  g_resources.writeFileContents(fileOf(P.myKey), lastPayload)
end)

-- Read the others' files
P.every("sync.read", cfg.writeInterval, function()
  local now = os.time()
  for _, m in ipairs(P.members) do
    if m.key ~= P.myKey then
      local f = fileOf(m.key)
      if g_resources.fileExists(f) then
        local ok, data = pcall(function()
          return json.decode(g_resources.readFileContents(f))
        end)
        -- half-written file -> decode error -> retry next round
        if ok and type(data) == "table" and tonumber(data.wt) and math.abs(now - data.wt) <= cfg.staleSeconds then
          S.ingest(m.key, data, "file")
        end
      end
    end
  end
end)
