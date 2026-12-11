-- Buyu defteri (her karakterin kendi): hangi buyu/rune var, ne ise yarar, ne kadar bekler.
-- Kaynaklar:
--   1) bota gomulu Eldervale meslek listesi (54_spelllist): oyundaki meslege gore, seviye/mana ile
--   2) istege bagli: "!spells" cevabi (profile.askSpells) ya da istemci tablosu (B.importClient)
--   3) oyunda atilan buyu (bot ya da sen yazdin) -> 700 ms icinde gelen sunucu bilgisi:
--      onSpellCooldown(id, ms) = bekleme, onGroupSpellCooldown(grup, ms) = 1 saldiri / 2 iyilestirme / 3 destek,
--      onMissle (benden hedefe) = tek hedef, mana dususu = mana, can artisi = kendi heal'i,
--      hata mesajlari: ogrenilmemis / meslek / seviye / magic level / mana / hedef gerek.
--   Sunucu bekleme bildirimi gonderiyorsa ve buyu sonrasi hic gelmediyse (2 kez) -> "etkisiz" (yanlis kelime).
-- Defter storage'da karakter basina kalici (P.store.book); panelde gosterilmez (sadece "Oto:" satiri).
local P = Party
if not P.isMember then
  return
end
local cfg = P.cfg.profile or {}
local B = { cast = nil, gcdUntil = {}, grpOkAt = {}, cdSeen = false, lastSay = -1e9, asked = false }
P.Book = B

P.store.book = type(P.store.book) == "table" and P.store.book or {}
local book = P.store.book
B.book = book
-- defter surumu: eski surumun yanlis kapattiklarini (gevsek "level" eslesmesi, bildirimsiz custom buyu
-- "etkisiz", yuzde manada "mana yok") bir kez temizle; ogrenilen bekleme/grup/tur kalir
-- surum 3: meslek listesi bota gomulu (54_spelllist) -> eski defter tamamen silinir, listeden yeniden kurulur
local BOOK_VER = 4
if P.store.bookVer ~= BOOK_VER then
  for k in pairs(book) do
    book[k] = nil
  end
  P.store.bookVer = BOOK_VER
end

local GROUP_NAME = { [1] = "saldiri", [2] = "heal", [3] = "destek" }
B.DEF_GCD = { [1] = 2000, [2] = 1000, [3] = 2000 } -- standart Tibia grup beklemesi (bildirim gelmezse)
B.GROUP_NAME = GROUP_NAME

-- Bilinen rune/potion'lar. Eldervale istemcisi 8.6 (860/Tibia.dat) -> once 8.6 id'leri; 12.x id'leri de
-- duruyor (baska sunucu). p = guc (yuksek once). Elle kullandigin eslya (kendine ya da yaratiga) de ogrenilir:
-- kendine kullaninca can artti -> potheal, mana artti -> potmana (or. sunucunun mana rune'u).
local RUNES = {
  -- 8.6
  [2268] = { n = "sudden death", k = "tek" },
  [2311] = { n = "heavy magic missile", k = "tek" },
  [2271] = { n = "icicle", k = "tek" },
  [2302] = { n = "fireball", k = "tek" },
  [2292] = { n = "stalagmite", k = "tek" },
  [2295] = { n = "holy missile", k = "tek" },
  [2304] = { n = "great fireball", k = "alan" },
  [2274] = { n = "avalanche", k = "alan" },
  [2315] = { n = "thunderstorm", k = "alan" },
  [2288] = { n = "stone shower", k = "alan" },
  [2313] = { n = "explosion", k = "alan" },
  [2273] = { n = "ultimate healing", k = "heal", p = 2 },
  [2265] = { n = "intense healing", k = "heal", p = 1 },
  [8473] = { n = "ultimate health potion", k = "potheal", p = 4 },
  [7591] = { n = "great health potion", k = "potheal", p = 3 },
  [7588] = { n = "strong health potion", k = "potheal", p = 2 },
  [7618] = { n = "health potion", k = "potheal", p = 1 },
  [8472] = { n = "great spirit potion", k = "potmana", p = 4 },
  [7590] = { n = "great mana potion", k = "potmana", p = 3 },
  [7589] = { n = "strong mana potion", k = "potmana", p = 2 },
  [7620] = { n = "mana potion", k = "potmana", p = 1 },
  -- 12.x
  [3155] = { n = "sudden death", k = "tek" },
  [3198] = { n = "heavy magic missile", k = "tek" },
  [3158] = { n = "icicle", k = "tek" },
  [3189] = { n = "fireball", k = "tek" },
  [3179] = { n = "stalagmite", k = "tek" },
  [3182] = { n = "holy missile", k = "tek" },
  [3191] = { n = "great fireball", k = "alan" },
  [3161] = { n = "avalanche", k = "alan" },
  [3202] = { n = "thunderstorm", k = "alan" },
  [3175] = { n = "stone shower", k = "alan" },
  [3200] = { n = "explosion", k = "alan" },
  [3160] = { n = "ultimate healing", k = "heal", p = 2 },
  [3152] = { n = "intense healing", k = "heal", p = 1 },
  [23375] = { n = "supreme health potion", k = "potheal", p = 5 },
  [7643] = { n = "ultimate health potion", k = "potheal", p = 4 },
  [239] = { n = "great health potion", k = "potheal", p = 3 },
  [236] = { n = "strong health potion", k = "potheal", p = 2 },
  [266] = { n = "health potion", k = "potheal", p = 1 },
  [23373] = { n = "ultimate mana potion", k = "potmana", p = 5 },
  [238] = { n = "great mana potion", k = "potmana", p = 3 },
  [237] = { n = "strong mana potion", k = "potmana", p = 2 },
  [268] = { n = "mana potion", k = "potmana", p = 1 },
}
for id, k in pairs(cfg.runes or {}) do
  local n = tonumber(id)
  if n then
    RUNES[n] = { n = "rune " .. n, k = k }
  end
end
B.RUNES = RUNES

local function norm(words)
  -- 'exura sio "Ad"' -> 'exura sio' (parametre defterde tutulmaz)
  local w = tostring(words or ""):lower():gsub('%s*".*$', ""):gsub("^%s+", ""):gsub("%s+$", "")
  return w
end
B.norm = norm

-- saldiri olmayan buyuler (grup 1 gorunse de oto saldirida atilmaz):
-- parti buyuleri (utori/utura mas sio), Wild Growth / alan olusturma (exevo grav), yiyecek/ok (exevo pan/con)
local function notAttack(w)
  return w:find("sio") ~= nil
    or w:find("^exevo grav") ~= nil
    or w:find("^exevo pan") ~= nil
    or w:find("^exevo con") ~= nil
end
B.notAttack = notAttack

-- kelimeden tahmin (sunucu bilgisi gelince duzelir): dalga/isin yon ister, exevo ... alan, exori <element> tek
-- (Eldervale: "exori fury" alan, "exori gran mas hur" alan, "utori kor" tek; ilk atislarda dogrulanir)
local function guessKind(w)
  if notAttack(w) then
    return "?"
  end
  if w:find("^exevo") and (w:find(" hur$") or w:find(" lux$")) then
    return "yon"
  end
  if
    w:find(" mas ")
    or w:find(" mas$")
    or w:find("^exevo")
    or w == "exori"
    or w == "exori gran"
    or w:find("^exori min")
  then
    return "alan"
  end
  if w:find("^exori") or w:find("^utori") then
    return "tek"
  end
  return "?"
end
-- standart Tibia buyuleri: turu kesin (oyunda oylamayla degismez; parti vuruslari oylamayi bozuyordu).
-- alan: yaricap (kendi etrafinda). Custom kelimeler (exevo surge vb.) tahmin + oylama ile kalir.
local SURE_SINGLE = {}
for _, w in ipairs({
  "exori vis",
  "exori tera",
  "exori flam",
  "exori frigo",
  "exori mort",
  "exori moe ico",
  "exori ico",
  "exori hur",
  "exori con",
  "exori san",
  "exori amp vis",
  "exori gran con",
  "exori gran ico",
  "exori gran vis",
  "exori gran tera",
  "exori gran flam",
  "exori gran frigo",
  "exori max vis",
  "exori max tera",
  "exori max flam",
  "exori max frigo",
}) do
  SURE_SINGLE[w] = true
end
local SURE_AREA = { ["exori"] = 1, ["exori gran"] = 1, ["exori min"] = 1, ["exori mas"] = 3, ["exevo mas san"] = 3 }
local function sureKind(w)
  if SURE_SINGLE[w] then
    return "tek"
  end
  if SURE_AREA[w] then
    return "alan", SURE_AREA[w]
  end
  if w:find("^exevo gran mas ") then
    return "alan", 5 -- ultimate explosion / rage of the skies / hells core / eternal winter / wrath of nature
  end
  return nil
end
B.sureKind = sureKind

local function guessGroup(w)
  if w:find("^exura") then
    return 2
  end
  if notAttack(w) then
    return nil
  end
  if
    w:find("^exori")
    or w:find("^utori")
    or (w:find("^exevo") and not w:find("^exevo pan") and not w:find("^exevo con"))
  then
    return 1
  end
  if w:find("^exura") then
    return 2
  end
  return nil
end

function B.entry(key, create)
  local e = book[key]
  if not e and create then
    e = { w = key, ok = 0, miss = 0 }
    book[key] = e
  end
  return e
end

local function addSpell(w, info, src)
  w = norm(w)
  if w == "" or w:find("^!") then
    return nil
  end
  local e = B.entry(w, true)
  if src == "liste" then
    -- sunucu listesi en guvenilir kaynak: daha once "etkisiz" sanildiysa geri ac
    e.src = "liste"
    if e.off == "etkisiz" then
      e.off, e.miss = nil, 0
    end
  else
    e.src = e.src or src
  end
  if info.name and info.name ~= "" then
    e.name = info.name
  end
  if info.lvl and not e.lvlLearned then
    e.lvl = info.lvl
  end
  if info.mana and not e.manaLearned then
    e.mana = info.mana
  end
  if info.manaPct then
    e.manaPct, e.mana = info.manaPct, nil -- "95%": azami mananin yuzdesi
  end
  if info.cd and not e.cdLearned then
    e.cd = info.cd
  end
  if info.grp and not e.grpLearned then
    e.grp = info.grp
  end
  e.grp = e.grp or guessGroup(w)
  if not e.kindLearned then
    e.kind = info.kind or e.kind or guessKind(w)
  end
  local sk, sr = sureKind(w)
  if sk then
    e.kind, e.kindLearned, e.kindSure, e.radius = sk, true, true, sr
  end
  return e
end
B.addSpell = addSpell

------------------------------------------------------------ 1) istemci tablosu
local function myVocs()
  local v = tonumber(P.me():getVocation()) or 0
  if v <= 0 then
    return {}
  end
  local base = ((v - 1) % 4) + 1 -- Eldervale 16 meslek: 1/5/9/13 MS ... (95_setup vocRole)
  return { [v] = true, [base] = true, [base + 4] = true }
end

function B.importClient(text)
  if not text then
    local ok, res = pcall(g_resources.readFileContents, "/modules/gamelib/spells.lua")
    text = ok and res or nil
  end
  if type(text) ~= "string" then
    return 0
  end
  local vocs, n = myVocs(), 0
  for line in string.gmatch(text, "[^\n]+") do
    local name, body = line:match("%[%s*'([^']+)'%s*%]%s*=%s*(%b{})")
    local words = body and body:match("words%s*=%s*'([^']+)'")
    local typ = body and body:match("type%s*=%s*'(%a+)'")
    if words and typ == "Instant" then
      local ok = false
      local vl = body:match("vocations%s*=%s*(%b{})") or ""
      for v in string.gmatch(vl, "%d+") do
        if vocs[tonumber(v)] then
          ok = true
        end
      end
      if ok then
        local grp = tonumber((body:match("group%s*=%s*{%s*%[(%d+)%]") or ""))
        local gms = tonumber((body:match("group%s*=%s*{%s*%[%d+%]%s*=%s*(%d+)") or ""))
        local e = addSpell(words, {
          name = name,
          lvl = tonumber(body:match("level%s*=%s*(%d+)") or ""),
          mana = tonumber(body:match("mana%s*=%s*(%d+)") or ""),
          cd = tonumber(body:match("exhaustion%s*=%s*(%d+)") or ""),
          grp = grp,
        }, "istemci")
        if e and gms and not e.gcdLearned then
          e.gcd = gms
        end
        n = n + 1
      end
    end
  end
  return n
end

------------------------------------------------------------ 2) "!spells" listesi
-- Bicim sunucuya gore degisir. Taninan satirlar:
--   "  exura vita - Ultimate Healing : 160"   (TFS spellbook)  /  "Spells for Level 30" basligi
--   "exori vis (Energy Strike) lvl 12 mana 20"  gibi serbest satirlar: kelime + level/mana sayilari
function B.parseList(text)
  if type(text) ~= "string" then
    return 0
  end
  local lvl, n = nil, 0
  for line in string.gmatch(text .. "\n", "([^\r\n]*)\r?\n") do
    -- Eldervale: "exori fury - Ultimate Groundshaker : 81", "utevo mana - Utevo Mana : 95%"
    local w, name, mana, pct = line:match("^%s*([%a][%a%s']-)%s+%-%s+(.-)%s*:%s*(%d+)%s*(%%?)")
    if not w then
      w, name = line:match("^%s*([%a][%a%s']-)%s+%-%s+(.-)%s*$")
    end
    local lo = " " .. line:lower()
    local hdr = lo:match("[^%a]level%s*:?%s*(%d+)")
    if w and #w <= 40 then
      local l = tonumber((lo:match("[^%a]lvl?%.?%s*:?%s*(%d+)") or "")) or lvl
      local m = tonumber(mana or "")
      local info = { name = name, lvl = l }
      if pct == "%" then
        info.manaPct = m
      else
        info.mana = m
      end
      addSpell(w, info, "liste")
      n = n + 1
    elseif hdr then
      lvl = tonumber(hdr)
    else
      -- serbest: "exori vis (Energy Strike) lvl 12 mana 20"
      local fw = line:match("^%s*(ex%a+[%a ]-)%s*[%(%[,:]") or line:match("^%s*(ut%a+[%a ]-)%s*[%(%[,:]")
      if fw then
        addSpell(fw, {
          lvl = tonumber((lo:match("[^%a]lvl?%.?%s*:?%s*(%d+)") or lo:match("[^%a]level%s*:?%s*(%d+)") or "")),
          mana = tonumber((lo:match("mana%s*:?%s*(%d+)") or "")),
          name = line:match("%(([^%)]+)%)"),
        }, "liste")
        n = n + 1
      end
    end
  end
  if n > 0 then
    B.listAt = os.time()
    P.log(string.format("Buyu listesi okundu: %d buyu", n), "booklist:" .. n)
  end
  return n
end

------------------------------------------------------------ 3) atilan buyuden ogrenme
local finish -- asagida
-- key: kelime ya da "#itemId" (rune). Bot ya da kullanici atinca cagrilir.
function B.noteCast(key, extra)
  local t = P.now()
  if B.cast then
    local old = B.cast
    B.cast = nil
    finish(old) -- onceki buyunun penceresi yenisiyle biter
  end
  local me = P.me()
  local att = g_game.getAttackingCreature()
  local tp = att and not att:isDead() and att:getPosition() or nil
  local target = tp and P.copyPos(tp) or (extra and extra.target)
  B.cast = {
    key = key,
    at = t,
    mana0 = me:getMana(),
    hp0 = me:getHealth(),
    target = target,
    targetId = att and att:getId(),
    near = target and P.countMonsters(2, target) or 0, -- hedefin yaninda baska canavar (tek/alan ayrimi)
    hits = {},
    my = P.copyPos(me:getPosition()),
  }
end

-- buyuden hemen sonra cani dusen canavarlar: 2+ -> alan, sadece hedef (yaninda baskasi varken) -> tek.
-- Yakin dovus vurusunda (exori ico) mermi yok; mermiye bakmak yetmez.
local lastHp = {}
P.on("creatureHp", function(c, hp)
  local ok, id, mon = pcall(function()
    return c:getId(), c:isMonster()
  end)
  if not ok or not mon then
    return
  end
  local cst = B.cast
  if cst and P.now() - cst.at <= 500 and hp < (lastHp[id] or 101) then
    cst.hits[id] = true
  end
  lastHp[id] = hp
end)

-- buyu soyle (diger moduller de bunu kullanir: ogrenme + ortak aralik)
function B.say(words)
  local key = norm(words)
  B.noteCast(key) -- once kayit: sunucu cevabi (bekleme/hata) hemen gelebilir
  B.lastSay = P.now()
  local e = B.entry(key)
  if e then
    e._last = B.lastSay
    -- grup bekleme tahmini (bildirim gelmeyen custom buyu icin; bildirim gelirse onu yazar)
    -- (sadece en az bir kez calistigi gorulen buyu: dogrulanmamis kelime gercek buyuleri bekletmesin)
    if e.grp and (e.ok or 0) > 0 then
      B.gcdUntil[e.grp] = math.max(B.gcdUntil[e.grp] or 0, B.lastSay + (e.gcd or B.DEF_GCD[e.grp] or 1000))
    end
  end
  say(words)
end

-- rune kullan (hedef: yaratik ya da kendim)
-- Acik cantada yoksa (canta kapali) ama daha once gorulduyse: hotkey gibi kullan
-- (g_game.useInventoryItemWith: konum 0xFFFF; sunucunun kendi vBot healer'i da boyle kullanir).
-- Sunucu "Sorry, not possible." derse 2 dk yok sayilir.
P.store.seenItems = P.store.seenItems or {}
local seenItems = P.store.seenItems
B.seenItems = seenItems
function B.useRune(id, target)
  local key = "#" .. id
  local item = findItem(id)
  if item then
    seenItems[tostring(id)] = true
  elseif not seenItems[tostring(id)] then
    return false
  end
  local e = B.entry(key, true)
  if not item and (e.noneUntil or 0) > P.now() then
    return false
  end
  B.noteCast(key, { target = target and target.getPosition and P.copyPos(target:getPosition()) })
  B.lastSay = P.now()
  e._last = B.lastSay
  if item then
    g_game.useWith(item, target)
  else
    pcall(g_game.useInventoryItemWith, id, target)
  end
  return true
end

local function curCast(maxMs)
  local c = B.cast
  if c and P.now() - c.at <= (maxMs or 700) then
    return c
  end
  return nil
end

if onSpellCooldown then
  onSpellCooldown(function(id, duration)
    B.cdSeen = true
    local c = curCast()
    if c then
      c.cd, c.cdId = duration, id
    end
  end)
end
if onGroupSpellCooldown then
  onGroupSpellCooldown(function(group, duration)
    B.cdSeen = true
    B.gcdUntil[group] = P.now() + (tonumber(duration) or 0)
    local c = curCast()
    if c and group >= 1 and group <= 3 and not c.grp then
      c.grp, c.gcd = group, duration
    end
  end)
end
if onMissle then
  onMissle(function(m)
    local c = curCast()
    if not c or not m then
      return
    end
    local ok, src, dst = pcall(function()
      return m:getSource(), m:getDestination()
    end)
    if ok and src and dst and c.my and P.samePos(src, c.my) and c.target and P.dist(dst, c.target) <= 1 then
      c.missile = true
    end
  end)
end
if onManaChange then
  onManaChange(function(_, mana, _, oldMana)
    local c = curCast()
    if c and oldMana and mana and oldMana > mana then
      c.manaDrop = math.max(c.manaDrop or 0, oldMana - mana)
    end
  end)
end
if onGameEditText then
  onGameEditText(function(_, _, _, text)
    if B.asked and type(text) == "string" then
      B.parseList(text)
    end
  end)
end

-- hata mesajlari (TFS/OTX getReturnMessage metinleri)
-- Kalip tam cumle parcasi: "X advanced to Level 501" gibi alakasiz mesaj buyuyu kapatmasin.
local FAIL = {
  { "need to learn this spell", "ogrenilmemis" },
  { "vocation cannot use this spell", "meslek" },
  { "enough magic level", "ml" },
  { "magic level is too low", "ml" },
  { "your level is too low", "seviye" },
  { "do not have enough level", "seviye" },
  { "not have enough mana", "mana" },
  { "only use it on creatures", "hedef" },
  { "only use this rune on creatures", "hedef" },
  { "target is too far", "uzak" },
  { "out of reach", "uzak" },
  { "you are exhausted", "bekleme" },
  { "can only be consumed by", "meslek" }, -- potion meslek/seviye kisiti (TFS 0.4: "...of level 80 or higher")
  { "can only be used by", "meslek" },
  { "sorry, not possible", "yok" }, -- hotkey kullanimi: esya ustunde yok
}
P.on("text", function(_, text)
  local l = tostring(text or ""):lower()
  -- !spells cevabi mesaj olarak gelebilir (cok satirli)
  if B.asked and P.now() - B.askedAt < 15000 and l:find("\n") then
    B.parseList(text)
  end
  local c = curCast()
  if not c then
    return
  end
  local e = B.entry(c.key)
  if not e then
    return
  end
  for _, f in ipairs(FAIL) do
    if l:find(f[1], 1, true) then
      c.fail = f[2]
      local me = P.me()
      if f[2] == "ogrenilmemis" or f[2] == "meslek" then
        e.off, e.offAt = f[2], os.time()
      elseif f[2] == "seviye" then
        e.off, e.offLvl = "seviye", me:getLevel()
      elseif f[2] == "ml" then
        e.off, e.offMl = "ml", me:getMagicLevel()
      elseif f[2] == "mana" then
        e.needMana = me:getMana() + 1
      elseif f[2] == "yok" and c.key:find("^#") then
        e.noneUntil, e.have = P.now() + 120000, false
      elseif f[2] == "hedef" and not e.kindSure then
        e.kind, e.kindLearned = "tek", true
      elseif f[2] == "bekleme" and e.grp then
        local now = P.now()
        B.gcdUntil[e.grp] = math.max(B.gcdUntil[e.grp] or 0, now + 1000) -- grup mesgul: bosuna deneme
        -- grup bos (son basarili grup buyusu grup beklemesinden once) ama "exhausted": bu buyunun kendi
        -- beklemesi uzun (8.6 bekleme bildirimi yok) -> en son basarisindan bu yana gecen sureden ogren
        local gOk = B.grpOkAt[e.grp] or -1e9
        if e.okAt and not e.cdLearned and now - gOk >= (e.gcd or B.DEF_GCD[e.grp] or 2000) then
          e.cd = math.min(cfg.maxCdMs or 120000, math.max(e.cd or 0, now - e.okAt + 500))
        end
      elseif f[2] == "uzak" and c.target then
        local d = P.dist(c.my, c.target)
        e.range = math.max(1, math.min(e.range or d, d - 1))
      end
      return
    end
  end
end)

-- kendi yazdigin buyu (sunucu basarili buyuyu de soyler): ogren
P.on("talk", function(name, _, mode, text)
  if mode ~= 1 or P.key(name) ~= P.myKey then
    return
  end
  local key = norm(text)
  local c = B.cast
  if c and c.key == key and P.now() - c.at < 400 then
    return -- botun kendi soyledigi
  end
  local e = B.entry(key)
  if e or guessGroup(key) or key:find("^ut") then
    B.entry(key, true)
    B.noteCast(key)
  end
end)

-- rune/potion'u elle kullandin (yaratik ya da kendin): defterde yoksa ekle
-- kendine: etkisi (can/mana artisi) finish'te ogrenilir -> oto profil gerekince kendisi kullanir
P.on("useWith", function(_, itemId, target)
  if not itemId or (B.cast and P.now() - B.cast.at < 200) then
    return
  end
  local ok, isCreature, isMe = pcall(function()
    return target:isCreature(), target:getId() == P.me():getId()
  end)
  if not ok or not isCreature then
    return
  end
  local key = "#" .. itemId
  local e = B.entry(key, true)
  e.rune = itemId
  e.w = e.w ~= key and e.w or ((RUNES[itemId] and RUNES[itemId].n) or key)
  e.have = true
  B.noteCast(key, { target = P.copyPos(target:getPosition()), self = isMe })
  if isMe and B.cast then
    B.cast.self = true
  end
end)

finish = function(c)
  local e = B.entry(c.key)
  if not e then
    return
  end
  local me = P.me()
  if c.fail then
    return
  end
  -- kendine kullanilan esya: can/mana artisi -> ne ise yaradigi
  if c.self and e.rune and not (RUNES[e.rune] and RUNES[e.rune].k) then
    if me:getMana() > (c.mana0 or 1e9) then
      e.kind, e.grp = "potmana", nil
    elseif me:getHealth() > (c.hp0 or 1e9) then
      e.kind, e.grp = "potheal", nil
    end
  end
  local hasHit = false
  for _ in pairs(c.hits or {}) do
    hasHit = true
  end
  -- basari kaniti: bekleme bildirimi, mermi, canavar hasari ya da mana dususu
  -- (custom buyu bildirim yollamayabilir)
  if c.cd or c.grp or c.missile or hasHit or c.manaDrop then
    e.ok, e.miss, e.silent = (e.ok or 0) + 1, 0, 0
    e.okAt = c.at
    if e.grp then
      B.grpOkAt[e.grp] = math.max(B.grpOkAt[e.grp] or -1e9, c.at)
    end
    if e.off == "etkisiz" then
      e.off = nil
    end
    if c.cd and c.cd > 0 then
      e.cd, e.cdLearned = c.cd, true
    end
    if c.grp then
      e.grp, e.grpLearned = c.grp, true
      e.gcd, e.gcdLearned = c.gcd, true
    end
    if c.manaDrop then
      e.mana, e.manaLearned = c.manaDrop, true
      e.needMana = nil
    end
    if me:getHealth() > (c.hp0 or 0) and e.grp == 2 then
      e.selfHeal = true
    end
    -- tek/alan oylamasi (diger uyelerin vuruslari karisabilir: 2 oy fark gerekir)
    if e.grp == 1 and not e.kindLearned and not e.rune and e.kind ~= "yon" and c.target then
      local n, hitTarget = 0, false
      for id in pairs(c.hits) do
        n = n + 1
        hitTarget = hitTarget or id == c.targetId
      end
      if c.missile then
        e.tv = (e.tv or 0) + 2
      elseif n >= 2 then
        e.av = (e.av or 0) + 1
      elseif n == 1 and hitTarget and (c.near or 0) >= 2 then
        e.tv = (e.tv or 0) + 1
      end
      if (e.av or 0) - (e.tv or 0) >= 2 then
        e.kind, e.kindLearned = "alan", true
      elseif (e.tv or 0) - (e.av or 0) >= 2 then
        e.kind, e.kindLearned = "tek", true
      end
    end
  else
    -- hedefe atilan saldiri buyusu ust uste hic iz birakmiyor (vurus/mermi/mana yok): sessizce calismiyor.
    -- "En guclu"yu bekleyen secim takilmasin: bir sure birak (listedeki dahil), retryMin sonra yeniden
    if e.grp == 1 and c.target and not c.key:find("^#") then
      e.silent = (e.silent or 0) + 1
      if e.silent >= (cfg.silentMax or 5) then
        e.off, e.offAt, e.silent = "etkisiz", os.time(), 0
        P.log("Oto: " .. (e.w or c.key) .. " etki birakmiyor, bir sure atilmayacak", "book:silent")
      end
    end
    if B.cdSeen and not c.key:find("^#") and e.src ~= "liste" then
      -- sunucunun !spells listesindeki buyu gercektir: custom buyu bekleme bildirimi yollamayabilir
      e.miss = (e.miss or 0) + 1
      if e.miss >= 2 then
        e.off, e.offAt = "etkisiz", os.time()
      end
    end
  end
end

-- kapali buyu tekrar denenebilir mi (seviye/ml atlayinca, ogrenilmemis: retryMin sonra)
function B.usable(e)
  if not e.off then
    return true
  end
  local me = P.me()
  if e.off == "seviye" and me:getLevel() > (e.offLvl or 0) then
    e.off = nil
  elseif e.off == "ml" and me:getMagicLevel() > (e.offMl or 0) then
    e.off = nil
  elseif
    (e.off == "ogrenilmemis" or e.off == "meslek" or e.off == "durum" or e.off == "etkisiz")
    and os.time() - (e.offAt or 0) > (cfg.retryMin or 30) * 60
  then
    e.off = nil
  end
  return e.off == nil
end

-- meslek: oyundaki vocation (Eldervale 16 meslek, 95_setup ile ayni), yoksa config rolu
function B.myRole()
  local v = tonumber(P.me():getVocation()) or 0
  if v > 0 then
    return ({ "sorcerer", "druid", "paladin", "knight" })[((v - 1) % 4) + 1]
  end
  return nil
end

-- gomulu meslek listesi (54_spelllist): seviye/mana buradan; "!spells" gerekmez
function B.loadBuiltin()
  if cfg.builtin == false or type(P.SPELL_LISTS) ~= "table" then
    return 0
  end
  -- meslek: oyundan (vocation); 8.6 protokolu gondermezse (0) config rolu (Party sekmesi)
  local role = B.myRole() or P.role
  local text = role and P.SPELL_LISTS[role]
  if not text or B.builtinRole == role then
    return 0
  end
  B.builtinRole = role
  local n = B.parseList(text)
  local extra = type(P.SPELL_EXTRA) == "table" and P.SPELL_EXTRA[role]
  if extra then
    n = n + B.parseList(extra)
  end
  P.log(
    string.format(
      "Oto profil: %s (vocation %s), %d buyu, seviye %d",
      role,
      tostring(P.me():getVocation()),
      n,
      P.me():getLevel()
    ),
    "builtin",
    0
  )
  return n
end

function B.reset()
  for k in pairs(book) do
    book[k] = nil
  end
  B.builtinRole = nil
  B.loadBuiltin()
  B.asked = false
end

-- ozet: "S3 A2 H2 B1 R2 -1" (tek, alan, heal, destek, rune, kapali)
function B.summary()
  local s, a, h, d, r, off = 0, 0, 0, 0, 0, 0
  for _, e in pairs(book) do
    if not B.usable(e) then
      off = off + 1
    elseif e.rune then
      r = r + 1
    elseif e.grp == 1 then
      if e.kind == "alan" or e.kind == "yon" then
        a = a + 1
      else
        s = s + 1
      end
    elseif e.grp == 2 then
      h = h + 1
    elseif e.grp == 3 then
      d = d + 1
    end
  end
  return string.format(
    "tek %d, alan %d, heal %d, destek %d, rune %d%s",
    s,
    a,
    h,
    d,
    r,
    off > 0 and (", kapali " .. off) or ""
  )
end

-- konsola dok (hata ayiklama: Party.Book.dump())
function B.dump()
  local keys = {}
  for k in pairs(book) do
    table.insert(keys, k)
  end
  table.sort(keys)
  info("[Party] Buyu defteri (" .. P.myName .. "): " .. B.summary())
  for _, k in ipairs(keys) do
    local e = book[k]
    info(
      string.format(
        "  %s | %s | %s | lvl %s | mana %s | %s ms%s",
        e.w or k,
        GROUP_NAME[e.grp or 0] or "?",
        e.rune and "rune" or (e.kind or "?"),
        tostring(e.lvl or "-"),
        tostring(e.mana or "-"),
        tostring(e.cd or "-"),
        e.off and (" | KAPALI: " .. e.off) or ""
      )
    )
  end
end

B.loadBuiltin()

P.on("beforeWrite", function(st)
  st.bk = B.summary()
end)

P.every("book", 100, function(t)
  local c = B.cast
  if c and t - c.at > 700 then
    B.cast = nil
    finish(c)
  end
  if not B.builtinRole then
    B.loadBuiltin() -- meslek yuklemede henuz gelmemis olabilir
  end
  -- oturum basinda bir kez "!spells" (config profile.askSpells; varsayilan kapali)
  if not B.asked and (cfg.askSpells or "") ~= "" and t - (B.bootAt or t) >= (cfg.askDelayMs or 4000) then
    B.asked, B.askedAt = true, t
    say(cfg.askSpells)
  end
  B.bootAt = B.bootAt or t
  -- ustumdeki bilinen rune'lar deftere
  if t - (B.runeScanAt or -1e9) > 5000 then
    B.runeScanAt = t
    for id, r in pairs(RUNES) do
      local key = "#" .. id
      local found = findItem(id) ~= nil
      if found then
        seenItems[tostring(id)] = true
      end
      if found or seenItems[tostring(id)] then
        local e = B.entry(key, true)
        e.rune, e.w = id, r.n
        e.kind, e.pow = r.k, r.p
        if r.k == "heal" then
          e.grp = 2
        elseif r.k == "potheal" or r.k == "potmana" then
          e.grp = nil
        elseif not e.grp then
          e.grp = 1
        end
        -- kapali cantada olabilir (once goruldu): "Sorry, not possible" gelene kadar var say
        e.have = found or (e.noneUntil or 0) <= t
      elseif book[key] then
        book[key].have = false
      end
    end
    -- elle ogrenilen esyalar (listede olmayan id: sunucunun mana rune'u gibi)
    for _, e in pairs(book) do
      if e.rune and not RUNES[e.rune] then
        local found = findItem(e.rune) ~= nil
        if found then
          seenItems[tostring(e.rune)] = true
        end
        e.have = found or (seenItems[tostring(e.rune)] and (e.noneUntil or 0) <= t) or false
      end
    end
  end
end)
