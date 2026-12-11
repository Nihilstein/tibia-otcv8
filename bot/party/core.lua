-- Party Controller 5 - core: config, kimlik, event bus, tick zamanlayici, yardimcilar
local P = Party
P.version = "5.0.0"
P.loaded = {}
P.ready = false

-- Sandbox'ta olmayan istemci sabitleri
P.K = { MouseLeft = 1, MouseRight = 2, ModNone = 0, ModCtrl = 1, ModAlt = 2, ModShift = 4 }
-- 0=N 1=E 2=S 3=W 4=NE 5=SE 6=SW 7=NW
P.DIRS = {
  [0] = { x = 0, y = -1 },
  { x = 1, y = 0 },
  { x = 0, y = 1 },
  { x = -1, y = 0 },
  { x = 1, y = -1 },
  { x = 1, y = 1 },
  { x = -1, y = 1 },
  { x = -1, y = -1 },
}

--------------------------------------------------------------------------
-- Varsayilan config (party/config.json bunun uzerine yazilir; eksik anahtarlar buradan gelir)
--------------------------------------------------------------------------
P.DEFAULT_CONFIG = {
  -- isimler oyun icinden: Party sekmesi > Parti kurulumu > "Bu karakteri ekle" (her clientta bir kez)
  leader = "",
  members = {
    { name = "", role = "knight" },
    { name = "", role = "druid" },
    { name = "", role = "paladin" },
    { name = "", role = "sorcerer" },
  },
  targetCaller = "", -- bos = lider
  -- liderde oyun ekraninda kontrol ikonlari (Ctrl+surukle ile tasinir); iconSize piksel (BotIcon varsayilani 50)
  ui = { icons = true, iconSize = 38, iconFont = "verdana-9px" },
  -- Karakter ozel: chars.<karakter adi> = { herhangi bir ayar } -> sadece o karakter icin gecerli.
  -- Ornek isim hicbir karaktere uymaz; kopyalayip adi degistir.
  chars = {
    ["Ornek Karakter"] = {
      follow = { spreadDistance = 5 },
      heal = { massHp = 70 },
      spells = { all = { { spell = "utani hur", every = 30000, notCombat = true } } },
    },
  },
  control = {
    mode = "auto",
    targetSync = true,
    buffs = true,
    exeta = true,
    heal = true,
    npcSync = true,
    pickup = true,
    roam = false,
    attack = true, -- oto profil: saldiri buyusu + rune (65_auto)
  },
  sync = {
    dirName = "sync",
    writeInterval = 100,
    heartbeat = 1000,
    peerTimeout = 2500,
    staleSeconds = 4,
    botServerFallback = true,
    botServerChannel = "party5-change-me",
    botServerInterval = 300,
  },
  party = {
    autoInvite = true,
    autoJoin = true,
    sharedExp = true,
    interval = 1500,
    autoRelog = true, -- olunce reviveMs sonra olum penceresini kapatip yeniden gir (takipci geri yurur)
    reviveMs = 3000,
  },
  follow = {
    interval = 100,
    frontGuard = 2,
    intentMs = 800, -- liderin yurume tusu yonu bu kadar sure 'on' sayilir
    spreadDistance = 4,
    maxPath = 60,
    repathMove = 2,
    stuckMs = 1500,
    transitionStagger = 250,
    transitionRetry = 900,
    doorRetry = 700,
    floorChangeMinimapColor = 210,
    autoHysteresis = 800,
    lostHoldMs = 3000,
  },
  target = {
    interval = 150,
    setChaseStand = true,
    disableTargetBotOnFollowers = true,
    disableCaveBotOnFollowers = true,
  },
  heal = {
    enabled = true,
    roles = { "druid" },
    interval = 100,
    minGap = 300,
    cooldownGroup = 2,
    sio = 'exura sio "{name}"',
    sioMana = 140,
    sioRange = 7,
    mass = "exura gran mas res",
    massMana = 150,
    massRadius = 4,
    massHp = 75,
    massMin = 2,
    priority = "", -- bos = lider
    priorityCritical = 60,
    prioritySio = 80,
    otherSio = 70,
    selfSkipBelow = 40, -- kendi canim bunun altindaysa (HealBot'a birak) baskasini iyilestirme
    burstLoss = 15,
    burstWindow = 900,
  },
  spells = {
    globalGap = 350,
    all = {},
    knight = {
      { spell = "exeta max res", every = 1500, flag = "exeta", monstersMin = 1, range = 2 },
      {
        spell = "utamo tempo",
        every = 10100,
        flag = "buffs",
        level = 200,
        exclusive = "tempo",
        switchDelay = 2000,
        combat = true,
        anyOf = { hpBelow = 72, monstersMin = 6 },
        range = 5,
      },
      {
        spell = "utito tempo",
        every = 10100,
        flag = "buffs",
        level = 200,
        exclusive = "tempo",
        switchDelay = 2000,
        combat = true,
        hpAbove = 82,
        monstersMax = 4,
        range = 5,
      },
    },
    paladin = {
      { spell = "holy bless", every = 10000, flag = "buffs", level = 400 },
      {
        spell = "utito tempo san",
        every = 10100,
        flag = "buffs",
        level = 200,
        combat = true,
        hpAbove = 82,
        monstersMax = 4,
        range = 5,
      },
    },
    druid = {
      {
        spell = "spirit bless",
        every = 10000,
        flag = "buffs",
        level = 400,
        exclusive = "mode",
        switchDelay = 2000,
        anyOf = { hpBelow = 72, monstersMin = 6, notCombat = true },
        range = 5,
      },
      {
        spell = "utito mage",
        every = 10100,
        flag = "buffs",
        exclusive = "mode",
        switchDelay = 2000,
        combat = true,
        hpAbove = 82,
        monstersMax = 4,
        range = 5,
      },
    },
    sorcerer = {
      {
        spell = "mage bless",
        every = 10000,
        flag = "buffs",
        level = 400,
        exclusive = "mode",
        switchDelay = 2000,
        anyOf = { hpBelow = 72, monstersMin = 6, notCombat = true },
        range = 5,
      },
      {
        spell = "utito mage",
        every = 10100,
        flag = "buffs",
        exclusive = "mode",
        switchDelay = 2000,
        combat = true,
        hpAbove = 82,
        monstersMax = 4,
        range = 5,
      },
    },
  },
  -- NPC senkronu: lider NPC ile konusunca takipciler ayni cumleleri sirayla soyler (70_npc)
  npc = { hearRange = 4, range = 3, gapMs = 900, replyWaitMs = 2500, staggerMs = 2500, staleSec = 30, reachMs = 12000 },
  -- Box/Orb: ustune basinca alinir. Once lider (bossa ve ulasabiliyorsa), yoksa en yakin takipci (75_pickup)
  pickup = { ids = { 32612, 35575 }, radius = 8, maxPath = 30, leader = true, leaderIdleMs = 1500 },
  -- Gezgin (lider, 80_roam): haritayi kendi acar, sonra canavari bol bolgelere gider. Varsayilan kapali.
  roam = {
    radius = 30, -- once bu cevrede sinir ara, yoksa 2x, sonra maxRadius (baslangica bagli degil)
    maxRadius = 150,
    backPenalty = 8, -- geldigi yone donmeme egilimi (kare)
    step = 2,
    cell = 8,
    maxPath = 60,
    fightRange = 6,
    attack = true,
    chase = true,
    minHp = 35,
    manualPauseMs = 5000,
    stuckMs = 6000,
    pzChaseMs = 15000, -- PZ'nin obur yanindaki canavara gecme denemesi (sonra birak)
    fightStuckMs = 8000, -- hedefin cani inmiyor ve yaklasamiyorsak birak (ulasilamayan canavar)
    heatHalfLifeMs = 600000,
  },
  -- Oto profil: her karakter kendi buyu/rune'larini ogrenir (55_book) ve kullanir (65_auto).
  -- Kaynak: istemci buyu tablosu + "!spells" listesi + oyunda atilan buyuden gelen sunucu bilgisi
  -- (bekleme ms, grup saldiri/iyilestirme/destek, tek hedef/alan, mana, hata mesajlari).
  profile = {
    enabled = true,
    leader = true, -- lider de (knight) heal/potion/taunt/saldiri/buff yapar; false = sadece takipciler
    builtin = true, -- meslege gore gomulu Eldervale buyu listesi (54_spelllist)
    askSpells = "", -- "!spells" yazip cevabini okumak icin doldur (varsayilan: gerek yok)
    askDelayMs = 4000,
    healLow = 50, -- bunun altinda en guclu kendi heal'i
    healHigh = 80, -- bunun altinda en ucuz kendi heal'i
    healRuneHp = 50, -- bunun altinda heal rune (UH/IH)
    potHp = 50, -- bunun altinda can potu
    manaPct = 60, -- mana % bunun altinda mana potu / mana rune
    itemGap = 1000, -- iki esya (pot/rune) arasi ms
    shield = { sorcerer = 101, druid = 101, paladin = 30 }, -- utamo vita: can % bunun altindaysa (101 = hep acik)
    tauntRange = 2, -- knight: bu mesafede canavar varsa exeta
    buffSelfMs = 10000, -- kendi buff'ini (utito/bless...) savasta en sik bu kadar
    buffPartyMs = 120000, -- parti buff'i (... mas sio) yakinda uye varken bu kadar
    waitBestMs = 2500, -- en guclu buyu bu surede hazir olacaksa zayifini atmaz, bekler
    waves = false, -- dalga/isin (exevo * hur/lux) kullan
    areaMin = 2, -- 1 canavar -> tek hedef, areaMin+ canavar -> alan
    areaRange = 3, -- alan buyusu: etrafimdaki canavar mesafesi
    runeArea = 2, -- alan rune: hedefin etrafi
    singleRange = 4, -- tek hedef buyu menzili (sunucu "too far" derse kendisi kisaltir)
    runeRange = 7,
    gap = 250, -- iki buyu arasi en az ms
    retryMin = 30, -- "ogrenilmemis" buyuyu kac dakika sonra yeniden dene
    -- ek rune/potion: { [itemId] = "tek" | "alan" | "heal" | "potheal" | "potmana" } (varsayilanlar 55_book RUNES)
    runes = {},
  },
  hotkeys = { mode = "F6", spread = "F7", stop = "F8", buffs = "F9", targetSync = "F10", chain = "F11" },
}

--------------------------------------------------------------------------
-- Yardimcilar
--------------------------------------------------------------------------
local function isList(t)
  return type(t) == "table" and t[1] ~= nil
end

function P.copy(v)
  if type(v) ~= "table" then
    return v
  end
  local r = {}
  for k, x in pairs(v) do
    r[k] = P.copy(x)
  end
  return r
end

-- dst (kullanici) uzerine src (varsayilan) eksiklerini doldurur; listeler bolunmez
local function fill(dst, src)
  for k, v in pairs(src) do
    if dst[k] == nil then
      dst[k] = P.copy(v)
    elseif type(v) == "table" and type(dst[k]) == "table" and not isList(v) and not isList(dst[k]) then
      fill(dst[k], v)
    end
  end
  return dst
end

function P.now()
  return now -- context.now: executor.lua:149 ve her tikte :173 (g_clock sandbox'ta yok)
end
function P.me()
  return g_game.getLocalPlayer()
end
function P.online()
  return g_game.isOnline() and P.me() ~= nil
end
-- Eldervale meslek adlari (sunucu vBot/extras.lua) -> temel rol
P.ROLE_ALIAS = {
  wizard = "sorcerer",
  illusionist = "sorcerer",
  priest = "druid",
  elementalist = "druid",
  barbarian = "knight",
  ninja = "knight",
  nobelman = "paladin",
  elf = "paladin",
}

function P.key(name)
  return tostring(name or ""):lower()
end
-- vBot CaveBot/TargetBot acik mi: sunucunun config'i farkli olabilir (Eldervale: config.lua:230
-- "attempt to index field 'switch'") -> hata yerine false
function P.botOn(bot)
  if type(bot) ~= "table" or type(bot.isOn) ~= "function" then
    return false
  end
  local ok, res = pcall(bot.isOn)
  return ok and res == true
end

function P.copyPos(p)
  if not p then
    return nil
  end
  return { x = p.x, y = p.y, z = p.z }
end
function P.samePos(a, b)
  return a ~= nil and b ~= nil and a.x == b.x and a.y == b.y and a.z == b.z
end
function P.dist(a, b)
  if not a or not b then
    return 999
  end
  return math.max(math.abs(a.x - b.x), math.abs(a.y - b.y))
end
function P.posKey(p)
  return p.x .. "," .. p.y .. "," .. p.z
end
function P.offset(p, d, n)
  local v = P.DIRS[d]
  n = n or 1
  return { x = p.x + v.x * n, y = p.y + v.y * n, z = p.z }
end
local function sign(n)
  if n > 0 then
    return 1
  elseif n < 0 then
    return -1
  end
  return 0
end
function P.dirTo(a, b)
  local dx, dy = sign(b.x - a.x), sign(b.y - a.y)
  for d = 0, 7 do
    local v = P.DIRS[d]
    if v.x == dx and v.y == dy then
      return d
    end
  end
  return nil
end
function P.hpPercent(c)
  if not c then
    return 0
  end
  if c == P.me() then
    local m = c:getMaxHealth()
    if m and m > 0 then
      return math.floor(c:getHealth() * 100 / m)
    end
  end
  return c:getHealthPercent() or 0
end
-- Eldervale gibi yuksek statli OTX: mana 0-100 normalize (yuzde) gelebilir (sunucunun vBot/vlib.lua yamasi).
-- O durumda gercek mana bilinemez -> hic kontrol etme (sunucu "not enough mana" der, tekrar denenir).
-- Eskiden sadece >100 maliyet atlaniyordu: %40 manada 60'lik haste hic atilmiyordu.
function P.hasMana(cost)
  cost = cost or 0
  local me = P.me()
  if me:getMaxMana() <= 100 then
    return true
  end
  return me:getMana() >= cost
end

function P.manaPercent()
  local me = P.me()
  local m = me:getMaxMana()
  if not m or m <= 1 then
    return 100
  end
  return math.floor(me:getMana() * 100 / m)
end

-- Log (tekrarlari kisar)
local lastLog = {}
local function throttled(key, every)
  local t = P.now()
  if lastLog[key] and t - lastLog[key] < (every or 5000) then
    return false
  end
  lastLog[key] = t
  return true
end
function P.log(msg, key, every)
  if throttled(key or msg, every) then
    info("[Party] " .. msg)
  end
end
function P.warn(msg, key, every)
  if throttled(key or msg, every) then
    warn("[Party] " .. msg)
  end
end

-- Istemci cooldown kontrolu (custom sunucularda hata verebilir -> false)
function P.groupCooldown(group)
  if not group then
    return false
  end
  local ok, res = pcall(function()
    return modules.game_cooldown.isGroupCooldownIconActive(group)
  end)
  return ok and res == true
end

--------------------------------------------------------------------------
-- Event bus: her handler ayri pcall icinde (bir hata digerlerini bozmaz)
--------------------------------------------------------------------------
P.handlers = {}
function P.on(ev, fn)
  P.handlers[ev] = P.handlers[ev] or {}
  table.insert(P.handlers[ev], fn)
end
function P.emit(ev, ...)
  local list = P.handlers[ev]
  if not list then
    return
  end
  for i = 1, #list do
    local ok, err = pcall(list[i], ...)
    if not ok then
      P.warn(ev .. " handler hatasi: " .. tostring(err), "ev:" .. ev .. i)
    end
  end
end

onPlayerPositionChange(function(newPos, oldPos)
  P.emit("selfMove", newPos, oldPos)
end)
onCreaturePositionChange(function(c, newPos, oldPos)
  P.emit("creatureMove", c, newPos, oldPos)
end)
onCreatureHealthPercentChange(function(c, hp)
  P.emit("creatureHp", c, hp)
end)
onTextMessage(function(mode, text)
  P.emit("text", mode, text)
end)
onTalk(function(name, level, mode, text, channelId, pos)
  P.emit("talk", name, level, mode, text, channelId, pos)
end)
onUse(function(pos, itemId, stackPos, subType)
  P.emit("use", pos, itemId, stackPos, subType)
end)
onUseWith(function(pos, itemId, target, subType)
  P.emit("useWith", pos, itemId, target, subType)
end)
onTurn(function(c, dir)
  P.emit("turn", c, dir)
end)

--------------------------------------------------------------------------
-- Tick zamanlayici: tek macro, her is ayri pcall + kendi araligi
--------------------------------------------------------------------------
P.ticks = {}
function P.every(name, interval, fn)
  table.insert(P.ticks, { name = name, interval = interval, fn = fn, last = 0 })
end

--------------------------------------------------------------------------
-- Config yukle
--------------------------------------------------------------------------
P.configPath = P.dir .. "/config.json"
function P.loadConfig()
  local user = {}
  if g_resources.fileExists(P.configPath) then
    local ok, res = pcall(function()
      return json.decode(g_resources.readFileContents(P.configPath))
    end)
    if ok and type(res) == "table" then
      user = res
    else
      P.warn("config.json JSON hatasi, varsayilanlar kullaniliyor: " .. tostring(res))
    end
  else
    g_resources.writeFileContents(P.configPath, json.encode(P.DEFAULT_CONFIG, 2))
    P.log("party/config.json olusturuldu - isimleri duzenleyin (Party sekmesi > Config duzenle)")
  end
  P.cfg = fill(user, P.DEFAULT_CONFIG)
  P.baseCfg = P.copy(P.cfg) -- karakter ozel ezmeden onceki ortak hal (editor bunu gosterir)
end
P.loadConfig()

--------------------------------------------------------------------------
-- Kimlik / roller
--------------------------------------------------------------------------
local me = P.me()
if not me then
  P.warn("Oyunda degilsiniz, Party Controller beklemede")
  return
end

P.myName = me:getName()
P.myKey = P.key(P.myName)

-- Karakter ozel ayar: config.json > chars.<isim> herhangi bir ayari SADECE o karakter icin ezer
-- (tablolar birlesir, listeler -or. spells.paladin- tamamen degisir). Yerinde: modullerin referanslari gorur.
local function override(dst, src)
  for k, v in pairs(src) do
    if type(v) == "table" and type(dst[k]) == "table" and not isList(v) and not isList(dst[k]) then
      override(dst[k], v)
    else
      dst[k] = P.copy(v)
    end
  end
end
if type(P.cfg.chars) == "table" then
  for name, ov in pairs(P.cfg.chars) do
    if P.key(name) == P.myKey and type(ov) == "table" then
      ov.members, ov.leader, ov.chars = nil, nil, nil -- parti yapisi ortak kalmali
      override(P.cfg, ov)
      P.log("Karakter ozel ayarlar uygulandi: " .. P.myName)
    end
  end
end
P.members, P.byKey, P.followers = {}, {}, {}
for i, m in ipairs(P.cfg.members) do
  if type(m) == "table" and m.name and m.name ~= "" then
    local e = { name = m.name, key = P.key(m.name), role = P.ROLE_ALIAS[P.key(m.role)] or P.key(m.role), index = i }
    table.insert(P.members, e)
    P.byKey[e.key] = e
  end
end
P.leaderKey = P.key(P.cfg.leader)
if not P.byKey[P.leaderKey] and P.members[1] then
  P.leaderKey = P.members[1].key
end
for _, m in ipairs(P.members) do
  if m.key ~= P.leaderKey then
    table.insert(P.followers, m)
  end
end
P.isMember = P.byKey[P.myKey] ~= nil
P.isLeader = P.isMember and P.myKey == P.leaderKey
P.role = P.isMember and P.byKey[P.myKey].role or nil
P.followerIndex = 0
for i, m in ipairs(P.followers) do
  if m.key == P.myKey then
    P.followerIndex = i
  end
end
P.callerKey = P.key((P.cfg.targetCaller ~= "" and P.cfg.targetCaller) or P.cfg.leader)

if not P.isMember then
  P.warn(
    "'" .. P.myName .. "' partide degil -> Party sekmesi > Parti kurulumu > 'Bu karakteri ekle'",
    "notmember",
    60000
  )
end

-- Kalici durum (karakter bazli; ayni profil dosyasini paylasan clientlar karismaz)
storage.party5 = storage.party5 or {}
storage.party5[P.myKey] = storage.party5[P.myKey] or {}
P.store = storage.party5[P.myKey]

--------------------------------------------------------------------------
-- Paylasilan durum ve lider kontrolleri
--------------------------------------------------------------------------
P.state = { tr = {} } -- bu clientin yayinladigi durum (10_sync yazar)
P.peers = {} -- diger uyelerin durumu: peers[key] = {s=state, at=ms, via=...}

if P.isLeader then
  P.store.ctl = fill(P.store.ctl or {}, P.cfg.control)
  P.state.ctl = P.store.ctl
end

function P.peerOnline(key)
  local p = P.peers[key]
  return p ~= nil and P.now() - p.at <= P.cfg.sync.peerTimeout
end

-- Liderin kontrol bayraklari (takipcide lider cevrimdisiysa son bilinen / varsayilan)
local lastCtl = P.copy(P.cfg.control)
function P.ctl()
  if P.isLeader then
    return P.store.ctl
  end
  local p = P.peers[P.leaderKey]
  if p and p.s and type(p.s.ctl) == "table" then
    lastCtl = p.s.ctl
  end
  return lastCtl
end

function P.setCtl(k, v)
  if not P.isLeader then
    return
  end
  P.store.ctl[k] = v
  P.emit("ctl", k, v)
end

-- Uye creature'u (ekranda gorunuyorsa)
local nameLookupAt = {}
function P.creatureOf(key)
  if key == P.myKey then
    return P.me()
  end
  local p = P.peers[key]
  local id = p and p.s and p.s.id
  local my = P.me():getPosition()
  if id then
    local c = g_map.getCreatureById(id)
    if c and not c:isRemoved() then
      local cp = c:getPosition()
      if cp and my and cp.z == my.z then
        return c
      end
    end
    return nil
  end
  -- id bilinmiyor (senkron yok): isimle ara (kisitli)
  local t = P.now()
  if nameLookupAt[key] and t - nameLookupAt[key] < 500 then
    return nil
  end
  nameLookupAt[key] = t
  local m = P.byKey[key]
  return m and getPlayerByName(m.name) or nil
end

-- Uye konumu: ekranda canli, degilse senkron
function P.memberInfo(key)
  local c = P.creatureOf(key)
  if c then
    return { pos = c:getPosition(), dir = c:getDirection(), visible = true, creature = c }
  end
  local p = P.peers[key]
  if p and p.s and p.s.pos and P.peerOnline(key) then
    return { pos = p.s.pos, dir = p.s.dir or 2, visible = false }
  end
  return nil
end

function P.roleIn(list)
  if type(list) ~= "table" then
    return false
  end
  for _, r in ipairs(list) do
    if P.key(r) == P.role then
      return true
    end
  end
  return false
end

-- Canavar sayimi (tick basina onbellek)
local monsterCache = { at = -1 }
function P.countMonsters(range, center)
  local t = P.now()
  if not center and monsterCache.at ~= t then
    monsterCache = { at = t }
  end
  local c = center or P.me():getPosition()
  local ck = range .. (center and P.posKey(center) or "")
  if not center and monsterCache[ck] then
    return monsterCache[ck]
  end
  local n = 0
  for _, s in ipairs(g_map.getSpectators(c, false)) do
    if s:isMonster() and not s:isDead() then
      local sp = s:getPosition()
      if sp and sp.z == c.z and P.dist(sp, c) <= range then
        n = n + 1
      end
    end
  end
  if not center then
    monsterCache[ck] = n
  end
  return n
end

-- Ana surucu macro
P.driver = macro(50, "Party Controller", function()
  if not P.online() then
    return
  end
  local t = P.now()
  for i = 1, #P.ticks do
    local k = P.ticks[i]
    if t - k.last >= k.interval then
      k.last = t
      local ok, err = pcall(k.fn, t)
      if not ok then
        P.warn(k.name .. ": " .. tostring(err), "tick:" .. k.name)
      end
    end
  end
end)
if storage._macros and storage._macros["Party Controller"] == nil then
  P.driver.setOn()
end

-- config.json degisince (oyun ici editor ya da elle) tum clientlar kendini yeniden yukler
local cfgText = g_resources.fileExists(P.configPath) and g_resources.readFileContents(P.configPath) or ""
P.every("config.watch", 2000, function()
  if not g_resources.fileExists(P.configPath) then
    return
  end
  local text = g_resources.readFileContents(P.configPath)
  if text == cfgText then
    return
  end
  local ok = pcall(json.decode, text)
  if not ok then
    return P.warn("config.json bozuk, yeniden yuklenmedi (duzeltip kaydet)", "cfgbad", 10000)
  end
  cfgText = text
  P.log("config.json degisti -> yeniden yukleniyor", "cfgreload", 0)
  reload()
end)

P.ready = true
