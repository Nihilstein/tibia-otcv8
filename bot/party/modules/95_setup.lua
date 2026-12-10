-- Parti kurulumu (JSON yazmadan): her clientta "Bu karakteri ekle", liderde "Lider yap", elle duzeltme + Kaydet.
-- Kaydedince config.json degisir -> core'daki config.watch 4 clienti yeniler.
local P = Party
local S = {}
P.Setup = S

local ROLES = { "knight", "druid", "paladin", "sorcerer" }
local ROLE_TR = { knight = "Knight", druid = "Druid", paladin = "Paladin", sorcerer = "Sorcerer" }
-- eski varsayilan config'teki yer tutucu isimler
local PLACEHOLDER = { tank = true, support = true, mage = true, pala = true }
S.SLOTS = 4

-- meslek id -> rol. Eldervale: 1/5/9/13 MS, 2/6/10/14 ED, 3/7/11/15 RP, 4/8/12/16 EK (sunucu vBot/extras.lua)
function S.vocRole(v)
  if type(v) ~= "number" or v <= 0 then
    return nil
  end
  return ({ "sorcerer", "druid", "paladin", "knight" })[((v - 1) % 4) + 1]
end

local function isEmpty(name)
  return name == nil or name == "" or PLACEHOLDER[P.key(name)] == true
end

-- dosyadaki guncel config (baska client az once kaydetmis olabilir)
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

-- cfg -> 4 slot (1. slot lider)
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

-- slot listesi gecerli mi? (isimler tekrar etmesin, en az bir isim)
function S.validate(slots)
  local seen = {}
  for i, s in ipairs(slots) do
    if s.name ~= "" then
      local k = P.key(s.name)
      if seen[k] then
        return false, "ayni isim iki kez: " .. s.name
      end
      seen[k] = true
    end
  end
  if not next_named(slots) then
    return false, "hic isim yok"
  end
  return true
end

-- slotlari config.json'a yaz (diger ayarlar korunur)
function S.save(slots)
  local ok, err = S.validate(slots)
  if not ok then
    P.warn("Kaydedilmedi: " .. err, "setup", 0)
    return false
  end
  -- lider satiri bossa ilk dolu satir lider olur ("Bu karakteri lider yap" ile degisir)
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
  P.log("Parti kaydedildi, 2 sn icinde 4 client yenilenir.", "setupok", 0)
  return true
end

-- bu karakteri listeye ekle/guncelle (meslek otomatik) ve kaydet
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
  -- once ayni roldeki bos uye slotu, sonra ilk bos uye slotu, en son bos lider slotu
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
    P.warn("Parti dolu (4 kisi). Once bir ismi sil.", "setup", 0)
    return false
  end
  slots[pick].name, slots[pick].role = P.myName, role or slots[pick].role
  return S.save(slots)
end

-- bu karakteri lider yap (1. slota al) ve kaydet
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
    -- listede yoksa: bos slota ekle
    for i = 2, #slots do
      if not idx and slots[i].name == "" then
        idx = i
        slots[i].name, slots[i].role = P.myName, role or slots[i].role
      end
    end
    if not idx then
      P.warn("Parti dolu (4 kisi). Once bir ismi sil.", "setup", 0)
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
local open = members() < 2 -- kurulum yapilmamissa acik gelsin
local toggle = UI.Button("")
local function setOpen(v)
  open = v
  toggle:setText((open and "[-] " or "[+] ") .. "Parti kurulumu")
  for _, w in ipairs(rows) do
    w:setVisible(open)
  end
end

local function add(w)
  table.insert(rows, w)
  return w
end

add(UI.Button("Bu karakteri ekle (meslek otomatik)", function()
  S.addMe()
end))
add(UI.Button("Bu karakteri lider yap", function()
  S.makeMeLeader()
end))
add(UI.Label("Elle duzelt (1. satir lider):"))
for i = 1, S.SLOTS do
  local params = { left = i == 1 and "Lider" or (i .. ". uye"), right = work[i].name }
  add(UI.LabelAndTextEdit(params, function(_, p)
    work[i].name = p.right or ""
  end))
  local roleBtn
  roleBtn = add(UI.Button("Rol: " .. ROLE_TR[work[i].role], function()
    local cur = 1
    for k, r in ipairs(ROLES) do
      if r == work[i].role then
        cur = k
      end
    end
    work[i].role = ROLES[(cur % #ROLES) + 1]
    roleBtn:setText("Rol: " .. ROLE_TR[work[i].role])
  end))
end
add(UI.Button("Kaydet (4 client yenilenir)", function()
  S.save(work)
end))

toggle.onClick = function()
  setOpen(not open)
end
setOpen(open)
