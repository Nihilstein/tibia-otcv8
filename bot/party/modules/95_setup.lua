-- Party setup (without writing JSON): "Add this character" on each client, "Make leader" on the leader,
-- manual edit + Save. Saving changes config.json -> config.watch in core reloads all 4 clients.
local P = Party
local S = {}
P.Setup = S

local ROLES = { "knight", "druid", "paladin", "sorcerer" }
local ROLE_TR = { knight = "Knight", druid = "Druid", paladin = "Paladin", sorcerer = "Sorcerer" }
S.SLOTS = 4

-- vocation id -> role. Eldervale: 1/5/9/13 MS, 2/6/10/14 ED, 3/7/11/15 RP, 4/8/12/16 EK (server vBot/extras.lua)
function S.vocRole(v)
  if type(v) ~= "number" or v <= 0 then
    return nil
  end
  return ({ "sorcerer", "druid", "paladin", "knight" })[((v - 1) % 4) + 1]
end

-- no placeholder names: real character names like "Tank" are possible (empty = "")
local function isEmpty(name)
  return name == nil or name == ""
end

-- current config from the file (another client may have just saved it)
local function fileCfg()
  if g_resources.fileExists(P.configPath) then
    local ok, res = pcall(function()
      return json.decode(g_resources.readFileContents(P.configPath))
    end)
    if ok and type(res) == "table" then
      return res
    end
  end
  return P.copy(P.baseCfg or P.DEFAULT_CONFIG)
end

-- cfg -> 4 slots (slot 1 = leader)
function S.slotsFrom(cfg)
  local slots = {}
  local leaderKey = P.key(cfg.leader or "")
  for _, m in ipairs(type(cfg.members) == "table" and cfg.members or {}) do
    if type(m) == "table" then
      local role = P.ROLE_ALIAS[P.key(m.role or "")] or P.key(m.role or "")
      local s = { name = isEmpty(m.name) and "" or m.name, role = ROLE_TR[role] and role or "knight" }
      if s.name ~= "" and P.key(s.name) == leaderKey then
        table.insert(slots, 1, s)
      else
        table.insert(slots, s)
      end
    end
  end
  while #slots < S.SLOTS do
    table.insert(slots, { name = "", role = ROLES[#slots + 1] or "knight" })
  end
  while #slots > S.SLOTS do
    table.remove(slots)
  end
  return slots
end

local function next_named(slots)
  for i, s in ipairs(slots) do
    if s.name ~= "" then
      return i
    end
  end
  return nil
end

-- is the slot list valid? (no duplicate names, at least one name)
function S.validate(slots)
  local seen = {}
  for i, s in ipairs(slots) do
    if s.name ~= "" then
      local k = P.key(s.name)
      if seen[k] then
        return false, "same name twice: " .. s.name
      end
      seen[k] = true
    end
  end
  if not next_named(slots) then
    return false, "no names"
  end
  return true
end

-- write the slots to config.json (other settings are kept)
function S.save(slots)
  local ok, err = S.validate(slots)
  if not ok then
    P.warn("Not saved: " .. err, "setup", 0)
    return false
  end
  -- if the leader row is empty the first filled row becomes leader (change it with "Make this character leader")
  if slots[1].name == "" then
    local i = next_named(slots)
    slots[1], slots[i] = slots[i], slots[1]
  end
  local cfg = fileCfg()
  cfg.members = {}
  for _, s in ipairs(slots) do
    table.insert(cfg.members, { name = s.name, role = s.role })
  end
  cfg.leader = slots[1].name
  g_resources.writeFileContents(P.configPath, json.encode(cfg, 2))
  P.log("Party saved, all 4 clients reload within 2 s.", "setupok", 0)
  return true
end

-- add/update this character in the list (vocation automatic) and save
function S.addMe()
  local me = P.me()
  local slots = S.slotsFrom(fileCfg())
  local role = S.vocRole(me:getVocation())
  for _, s in ipairs(slots) do
    if P.key(s.name) == P.myKey then
      s.role = role or s.role
      return S.save(slots)
    end
  end
  -- first an empty member slot with the same role, then the first empty member slot, last the empty leader slot
  local pick
  for i = 2, S.SLOTS do
    if not pick and slots[i].name == "" and slots[i].role == role then
      pick = i
    end
  end
  for i = 2, S.SLOTS do
    if not pick and slots[i].name == "" then
      pick = i
    end
  end
  if not pick and slots[1].name == "" then
    pick = 1
  end
  if not pick then
    P.warn("Party is full (4 characters). Remove a name first.", "setup", 0)
    return false
  end
  slots[pick].name, slots[pick].role = P.myName, role or slots[pick].role
  return S.save(slots)
end

-- make this character leader (move it to slot 1) and save
function S.makeMeLeader()
  local slots = S.slotsFrom(fileCfg())
  local idx
  for i, s in ipairs(slots) do
    if P.key(s.name) == P.myKey then
      idx = i
    end
  end
  if not idx then
    local role = S.vocRole(P.me():getVocation())
    -- not in the list: add it to an empty slot
    for i = 2, #slots do
      if not idx and slots[i].name == "" then
        idx = i
        slots[i].name, slots[i].role = P.myName, role or slots[i].role
      end
    end
    if not idx then
      P.warn("Party is full (4 characters). Remove a name first.", "setup", 0)
      return false
    end
  end
  slots[1], slots[idx] = slots[idx], slots[1]
  return S.save(slots)
end

------------------------------------------------------------ panel
local function members()
  local n = 0
  for _, m in ipairs(P.members) do
    if not isEmpty(m.name) then
      n = n + 1
    end
  end
  return n
end

UI.Separator()
local work = S.slotsFrom(fileCfg())
local rows = {}
local open = members() < 2 -- open by default if setup isn't done yet
local toggle = UI.Button("")
local function setOpen(v)
  open = v
  toggle:setText((open and "[-] " or "[+] ") .. "Party setup")
  for _, w in ipairs(rows) do
    w:setVisible(open)
  end
end

local function add(w)
  table.insert(rows, w)
  return w
end

add(UI.Button("Add this character (vocation automatic)", function()
  S.addMe()
end))
add(UI.Button("Make this character leader", function()
  S.makeMeLeader()
end))
add(UI.Label("Edit manually (row 1 = leader):"))
for i = 1, S.SLOTS do
  local params = { left = i == 1 and "Leader" or ("Member " .. i), right = work[i].name }
  add(UI.LabelAndTextEdit(params, function(_, p)
    work[i].name = p.right or ""
  end))
  local roleBtn
  roleBtn = add(UI.Button("Role: " .. ROLE_TR[work[i].role], function()
    local cur = 1
    for k, r in ipairs(ROLES) do
      if r == work[i].role then
        cur = k
      end
    end
    work[i].role = ROLES[(cur % #ROLES) + 1]
    roleBtn:setText("Role: " .. ROLE_TR[work[i].role])
  end))
end
add(UI.Button("Save (reloads all 4 clients)", function()
  S.save(work)
end))

toggle.onClick = function()
  setOpen(not open)
end
setOpen(open)
