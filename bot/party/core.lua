-- Party Controller 5 - core: config, identity, event bus, tick scheduler, helpers
local P = Party
P.version = "5.0.0"
P.loaded = {}
P.ready = false

-- Client constants missing from the sandbox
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
-- Default config (party/config.json is layered on top; missing keys come from here)
--------------------------------------------------------------------------
P.DEFAULT_CONFIG = {
  -- names in game: Party tab > Party setup > "Add this character" (once per client)
  leader = "",
  members = {
    { name = "", role = "knight" },
    { name = "", role = "druid" },
    { name = "", role = "paladin" },
    { name = "", role = "sorcerer" },
  },
  targetCaller = "", -- empty = leader
  -- control icons on the leader's game screen (move with Ctrl+drag); iconSize in pixels (BotIcon default 50)
  ui = { icons = true, iconSize = 38, iconFont = "verdana-9px" },
  -- Per character: chars.<character name> = { any setting } -> applies to that character only.
  -- The example name matches no character; copy it and change the name.
  chars = {
    ["Example Character"] = {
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
    attack = true, -- auto profile: attack spell + rune (65_auto)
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
    autoRelog = true, -- on death: after reviveMs close the death window and log back in (follower walks back)
    reviveMs = 3000,
  },
  follow = {
    interval = 50,
    frontGuard = 2,
    intentMs = 800, -- the leader's walk key direction counts as 'ahead' for this long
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
    priority = "", -- empty = leader
    priorityCritical = 60,
    prioritySio = 80,
    otherSio = 70,
    selfSkipBelow = 40, -- if my own hp is below this (leave it to HealBot), don't heal others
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
  -- NPC sync: when the leader talks to an NPC, followers say the same lines in turn (70_npc)
  npc = { hearRange = 4, range = 3, gapMs = 900, replyWaitMs = 2500, staggerMs = 2500, staleSec = 30, reachMs = 12000 },
  -- Box/Orb: picked up by stepping on it. Leader first (if idle and reachable), else the nearest follower (75_pickup)
  pickup = { ids = { 32612, 35575 }, radius = 8, maxPath = 30, leader = true, leaderIdleMs = 1500 },
  -- hidden talent: "Do you see me?" above an object -> every member walks there and uses it once
  talent = {
    enabled = true,
    texts = { "do you see me" },
    range = 30,
    useGapMs = 700,
    maxTries = 8,
    giveUpMs = 30000,
    keepMin = 30,
    leash = 12, -- followers: only talents this close to the leader (following comes first)
  },
  -- empty neck (amulet of loss used up on death) -> buy one with the server command
  aol = {
    enabled = true,
    cmd = "!aol",
    checkMs = 1000,
    settleMs = 3000,
    retryMs = 15000,
    maxTries = 2,
    backoffMs = 600000,
  },
  -- Roam (leader, 80_roam): explores the map by itself, then goes to monster-rich areas. Off by default.
  roam = {
    radius = 30, -- look for a frontier within this radius first, else 2x, then maxRadius (not tied to the start)
    maxRadius = 150,
    backPenalty = 8, -- tendency not to turn back the way it came (tiles)
    step = 2,
    cell = 8,
    maxPath = 60,
    fightRange = 6,
    attack = true,
    chase = true,
    minHp = 35,
    manualPauseMs = 5000,
    stuckMs = 6000,
    pzChaseMs = 15000, -- trying to reach a monster on the other side of a PZ (then give up)
    fightStuckMs = 8000, -- give up if the target's hp doesn't drop and we can't get closer (unreachable monster)
    heatHalfLifeMs = 600000,
    townRadius = 30, -- remembered town area (no roaming inside)
    townCheckMs = 2000, -- after a teleport/login: look this long for monsters before deciding "town"
  },
  -- Auto profile: each character learns its own spells/runes (55_book) and uses them (65_auto).
  -- Source: client spell table + "!spells" list + server info from spells cast in game
  -- (cooldown ms, group attack/healing/support, single target/area, mana, error messages).
  profile = {
    enabled = true,
    leader = true, -- the leader (knight) also does heal/potion/taunt/attack/buff; false = followers only
    builtin = true, -- built-in Eldervale spell list per vocation (54_spelllist)
    askSpells = "", -- fill in to say "!spells" and read the reply (default: not needed)
    askDelayMs = 4000,
    -- user rule: UH/MR constantly at 99%; heal spells only under heavy damage
    healLow = 60, -- below this: strongest own heal
    healHigh = 60, -- below this: cheapest own heal (same as healLow = strongest only)
    healRuneHp = 99, -- below this: heal rune (UH/IH)
    potHp = 50, -- below this: health potion
    manaPct = 99, -- mana % below this: mana potion / mana rune
    itemGap = 1000, -- ms between two items (potion/rune)
    shield = { sorcerer = 101, druid = 101, paladin = 30 }, -- utamo vita: when hp % is below this (101 = always on)
    tauntRange = 2, -- knight: exeta if a monster is within this distance
    buffSelfMs = 10000, -- own buff (utito/bless...) at most this often in combat
    buffPartyMs = 120000, -- party buff (... mas sio) this often while a member is nearby
    waitBestMs = 2500, -- if the strongest spell is ready within this time, wait instead of casting a weaker one
    waves = false, -- use waves/beams (exevo * hur/lux)
    areaMin = 2, -- 1 monster -> single target, areaMin+ monsters -> area
    areaRange = 3, -- area spell: distance of the monsters around me
    runeArea = 2, -- area rune: around the target
    singleRange = 7, -- single-target spell range (shortened automatically if the server says "too far")
    runeRange = 7,
    gap = 250, -- minimum ms between two spells
    retryMin = 30, -- retry an "unlearned" spell after this many minutes
    -- extra runes/potions: { [itemId] = "single" | "area" | "heal" | "potheal" | "potmana" } (defaults: 55_book RUNES)
    runes = {},
  },
  hotkeys = { mode = "F6", spread = "F7", stop = "F8", buffs = "F9", targetSync = "F10", chain = "F11" },
}

--------------------------------------------------------------------------
-- Helpers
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

-- fills entries missing in dst (user) from src (defaults); lists are not merged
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
  return now -- context.now: executor.lua:149 and on every tick :173 (g_clock is not in the sandbox)
end
function P.me()
  return g_game.getLocalPlayer()
end
function P.online()
  return g_game.isOnline() and P.me() ~= nil
end
-- Eldervale vocation names (server vBot/extras.lua) -> base role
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
-- is vBot CaveBot/TargetBot on: the server's config may differ (Eldervale: config.lua:230
-- "attempt to index field 'switch'") -> false instead of an error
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
-- High-stat OTX like Eldervale: mana may arrive normalized to 0-100 (percent) (the server's vBot/vlib.lua patch).
-- Then the real mana is unknown -> don't check at all (server says "not enough mana", it is retried).
-- Previously only costs >100 were skipped: a 60-mana haste was never cast at 40% mana.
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

-- Log (throttles repeats)
local lastLog = {}
local function throttled(key, every)
  local t = P.now()
  if lastLog[key] and t - lastLog[key] < (every or 5000) then
    return false
  end
  lastLog[key] = t
  return true
end
-- status/diagnostic lines: client terminal only (Ctrl+T), not the bot panel (user request: nothing visible there).
-- print = corelib/util.lua print -> g_logger. Real problems still show in the panel (P.warn).
function P.log(msg, key, every)
  if throttled(key or msg, every) then
    print("[Party] " .. msg)
  end
end
function P.warn(msg, key, every)
  if throttled(key or msg, every) then
    warn("[Party] " .. msg)
  end
end

-- Client cooldown check (may error on custom servers -> false)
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
-- Event bus: each handler in its own pcall (one error doesn't break the others)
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
      P.warn(ev .. " handler error: " .. tostring(err), "ev:" .. ev .. i)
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
-- Tick scheduler: single macro, each job in its own pcall + own interval
--------------------------------------------------------------------------
P.ticks = {}
function P.every(name, interval, fn)
  table.insert(P.ticks, { name = name, interval = interval, fn = fn, last = 0 })
end

--------------------------------------------------------------------------
-- Load config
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
      P.warn("config.json JSON error, using defaults: " .. tostring(res))
    end
  else
    g_resources.writeFileContents(P.configPath, json.encode(P.DEFAULT_CONFIG, 2))
    P.log("party/config.json created - edit the names (Party tab > Edit config)")
  end
  P.cfg = fill(user, P.DEFAULT_CONFIG)
  P.baseCfg = P.copy(P.cfg) -- shared state before per-character overrides (the editor shows this)
end
P.loadConfig()

--------------------------------------------------------------------------
-- Identity / roles
--------------------------------------------------------------------------
local me = P.me()
if not me then
  P.warn("Not in game, Party Controller is waiting")
  return
end

P.myName = me:getName()
P.myKey = P.key(P.myName)

-- Per-character settings: config.json > chars.<name> overrides any setting ONLY for that character
-- (tables are merged, lists -e.g. spells.paladin- are replaced entirely). In place: modules' references see it.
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
      ov.members, ov.leader, ov.chars = nil, nil, nil -- the party structure must stay shared
      override(P.cfg, ov)
      P.log("Per-character settings applied: " .. P.myName)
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
    "'" .. P.myName .. "' is not in the party -> Party tab > Party setup > 'Add this character'",
    "notmember",
    60000
  )
end

-- Persistent state (per character; clients sharing the same profile file don't mix)
storage.party5 = storage.party5 or {}
storage.party5[P.myKey] = storage.party5[P.myKey] or {}
P.store = storage.party5[P.myKey]

--------------------------------------------------------------------------
-- Shared state and leader controls
--------------------------------------------------------------------------
P.state = { tr = {} } -- state this client publishes (written by 10_sync)
P.peers = {} -- other members' state: peers[key] = {s=state, at=ms, via=...}

if P.isLeader then
  P.store.ctl = fill(P.store.ctl or {}, P.cfg.control)
  P.state.ctl = P.store.ctl
end

function P.peerOnline(key)
  local p = P.peers[key]
  return p ~= nil and P.now() - p.at <= P.cfg.sync.peerTimeout
end

-- Leader's control flags (on a follower with the leader offline: last known / default)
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

-- Member creature (if visible on screen)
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
  -- id unknown (no sync): look up by name (throttled)
  local t = P.now()
  if nameLookupAt[key] and t - nameLookupAt[key] < 500 then
    return nil
  end
  nameLookupAt[key] = t
  local m = P.byKey[key]
  return m and getPlayerByName(m.name) or nil
end

-- Member position: live if on screen, else from sync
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

-- Monster count (cached per tick)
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

-- Main driver macro
-- unnamed: no on/off switch in the panel, always enabled (main.lua: "unnamed macros are enabled by default")
P.driver = macro(50, function()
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

-- when config.json changes (in-game editor or by hand) every client reloads itself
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
    return P.warn("config.json is broken, not reloaded (fix it and save)", "cfgbad", 10000)
  end
  cfgText = text
  P.log("config.json changed -> reloading", "cfgreload", 0)
  reload()
end)

P.ready = true
