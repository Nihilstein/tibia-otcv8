-- Cantadaki taninmayan esyalar (sunucuya ozel mana rune gibi, id listede yok): her esya turune bir kez
-- look atilir, sunucunun "You see 12 mana runes." cevabindan turu cikar (mana -> potmana, heal rune -> heal,
-- health potion -> potheal). Sonuc karakter hafizasinda (P.store.looked): yeniden look atilmaz.
-- Bulunan esya B.RUNES'a eklenir: defter taramasi (55_book) girdiyi acar, 65_auto gerektiginde kendine basar.
-- Sadece "kullan ... ile" (multi-use) esyalara bakilir (rune/potion/sise); canta acik olmali (8.6).
local P = Party
local B = P.Book
local cfg = P.cfg.profile
if not B or cfg.identify == false then
  return
end
local RUNES = B.RUNES
P.store.looked = P.store.looked or {}
local looked = P.store.looked -- "id" -> { n = ad, k = tur } | false (ise yaramaz)
local I = { pending = nil, scanAt = -1e9, fails = {} }
P.Identify = I

-- esya adindan tur (nil: bilinmiyor / kullanilmaz)
function I.classify(name)
  local n = tostring(name or ""):lower()
  if n:find("shield") or n:find("empty") then
    return nil
  end
  local rune = n:find("rune") ~= nil
  if n:find("mana") and (rune or n:find("potion") or n:find("fluid")) then
    return "potmana"
  end
  if rune and n:find("heal") then
    return "heal"
  end
  if n:find("health potion") or n:find("healing potion") or n:find("life ?fluid") then
    return "potheal"
  end
  return nil
end

-- "You see 12 mana runes (x charges).\nIt weighs..." -> "12 mana runes"
function I.nameOf(text)
  local s = tostring(text or ""):match("^You see (.-)[%.\n]") or ""
  s = s:gsub("%s*%(.*$", "")
  return s
end

local function apply(id, v)
  if RUNES[id] then
    return
  end
  RUNES[id] = { n = v.n, k = v.k, p = 0 }
  B.runeScanAt = nil -- defter taramasi hemen
end

for key, v in pairs(looked) do
  local id = tonumber(key)
  if id and type(v) == "table" and v.k then
    apply(id, v)
  end
end

local function call(obj, name)
  local ok, res = pcall(function()
    return obj[name](obj)
  end)
  return ok and res
end

-- canta ici: bakilmamis ilk multi-use esya
local function nextUnknown()
  local ok, conts = pcall(getContainers)
  if not ok or type(conts) ~= "table" then
    return nil
  end
  for _, c in pairs(conts) do
    local items = call(c, "getItems") or {}
    for _, item in ipairs(items) do
      local id = call(item, "getId")
      if
        id
        and not RUNES[id]
        and looked[tostring(id)] == nil
        and not call(item, "isContainer")
        and call(item, "isMultiUse")
      then
        return item, id
      end
    end
  end
  return nil
end

function I.hasUnknown()
  return I.pending ~= nil or nextUnknown() ~= nil
end

P.on("text", function(_, text)
  local pd = I.pending
  if not pd or type(text) ~= "string" or not text:find("^You see ") then
    return
  end
  I.pending = nil
  local name = I.nameOf(text)
  local kind = I.classify(name)
  local key = tostring(pd.id)
  if kind then
    local v = { n = name:gsub("^an? ", ""):gsub("^%d+ ", ""), k = kind }
    looked[key] = v
    apply(pd.id, v)
    P.log(string.format("Esya tanindi: %s (#%d) -> %s", v.n, pd.id, kind), "identify", 0)
  else
    looked[key] = false
  end
end)

P.every("identify", 500, function(t)
  local pd = I.pending
  if pd then
    if t - pd.at < 2000 then
      return
    end
    -- cevap gelmedi: iki denemeden sonra birak
    local key = tostring(pd.id)
    I.fails[key] = (I.fails[key] or 0) + 1
    if I.fails[key] >= 2 then
      looked[key] = false
    end
    I.pending = nil
  end
  if t - I.scanAt < (I.fast and 700 or cfg.identifyMs or 3000) then
    return
  end
  I.scanAt = t
  local item, id = nextUnknown()
  if item then
    I.pending = { id = id, at = t }
    pcall(g_game.look, item)
  end
end)

-- teshis (konsol, dakikada bir): can/mana esyalari ve nasil kullanilacagi
P.every("itemdiag", 1000, function(t)
  I.diagAt = I.diagAt or (t - 50000) -- ilk satir ~10 sn sonra
  if t - I.diagAt < 60000 then
    return
  end
  I.diagAt = t
  local parts = {}
  for k, e in pairs(B.book) do
    if e.rune and (e.kind == "heal" or e.kind == "potheal" or e.kind == "potmana") then
      local where = findItem(e.rune) and "acik canta" or (e.have and "hotkey" or "yok")
      table.insert(parts, string.format("%s #%d %s: %s", e.w or k, e.rune, e.kind, where))
    end
  end
  table.sort(parts)
  local text = #parts > 0 and table.concat(parts, ", ") or "can/mana esyasi yok (canta bir kez acik olmali)"
  P.log("Esyalar: " .. text, "itemdiag", 0)
end)
