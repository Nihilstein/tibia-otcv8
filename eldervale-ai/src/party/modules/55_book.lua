-- Spell book (one per character): which spells/runes exist, what they do, how long they cool down.
-- Sources:
--   1) Eldervale vocation list built into the bot (54_spelllist): by in-game vocation, with level/mana
--   2) optional: "!spells" reply (profile.askSpells) or the client table (B.importClient)
--   3) a spell cast in game (by the bot or typed by you) -> server info arriving within 700 ms:
--      onSpellCooldown(id, ms) = cooldown, onGroupSpellCooldown(group, ms) = 1 attack / 2 healing / 3 support,
--      onMissle (from me to target) = single target, mana drop = mana, hp gain = self heal,
--      error messages: unlearned / vocation / level / magic level / mana / needs target.
--   If the server sends cooldown notices but none came after the cast (2 times) -> "noeffect" (wrong words).
-- The book persists per character in storage (P.store.book); not shown on the panel (only the "Auto:" line).
local P = Party
if not P.isMember then
  return
end
local cfg = P.cfg.profile or {}
local B = { cast = nil, gcdUntil = {}, grpOkAt = {}, grpGoodAt = {}, cdSeen = false, lastSay = -1e9, asked = false }
P.Book = B

P.store.book = type(P.store.book) == "table" and P.store.book or {}
local book = P.store.book
B.book = book
-- book version: clear once what an older version wrongly switched off (loose "level" match, custom spell
-- without notices "noeffect", "no mana" on percent mana); learned cooldown/group/kind is kept
-- version 3: vocation list built into the bot (54_spelllist) -> old book is wiped, rebuilt from the list
-- version 5: kind/off values translated to English -> old book is wiped
local BOOK_VER = 5
if P.store.bookVer ~= BOOK_VER then
  for k in pairs(book) do
    book[k] = nil
  end
  P.store.bookVer = BOOK_VER
end
-- cooldowns "learned" from stray "exhausted" answers were inflated (up to 2 min): forget the guessed ones once
if P.store.cdFix ~= 1 then
  for _, e in pairs(book) do
    if type(e) == "table" and not e.cdLearned then
      e.cd, e.cdEx, e.exN = nil, nil, nil
    end
  end
  P.store.cdFix = 1
end

local GROUP_NAME = { [1] = "attack", [2] = "heal", [3] = "support" }
B.DEF_GCD = { [1] = 2000, [2] = 1000, [3] = 2000 } -- standard Tibia group cooldown (if no notice arrives)
B.DEF_CD = { [1] = 2000, [2] = 1000, [3] = 2000 } -- own cooldown assumed until the server says otherwise
B.GROUP_NAME = GROUP_NAME

-- Known runes/potions. Eldervale client is 8.6 (860/Tibia.dat) -> 8.6 ids first; 12.x ids are kept too
-- (other servers). p = power (higher first). Items you use by hand (on yourself or a creature) are learned too:
-- used on yourself and hp rose -> potheal, mana rose -> potmana (e.g. the server's mana rune).
local RUNES = {
  -- 8.6
  [2268] = { n = "sudden death", k = "single" },
  [2311] = { n = "heavy magic missile", k = "single" },
  [2271] = { n = "icicle", k = "single" },
  [2302] = { n = "fireball", k = "single" },
  [2292] = { n = "stalagmite", k = "single" },
  [2295] = { n = "holy missile", k = "single" },
  [2304] = { n = "great fireball", k = "area" },
  [2274] = { n = "avalanche", k = "area" },
  [2315] = { n = "thunderstorm", k = "area" },
  [2288] = { n = "stone shower", k = "area" },
  [2313] = { n = "explosion", k = "area" },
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
  [3155] = { n = "sudden death", k = "single" },
  [3198] = { n = "heavy magic missile", k = "single" },
  [3158] = { n = "icicle", k = "single" },
  [3189] = { n = "fireball", k = "single" },
  [3179] = { n = "stalagmite", k = "single" },
  [3182] = { n = "holy missile", k = "single" },
  [3191] = { n = "great fireball", k = "area" },
  [3161] = { n = "avalanche", k = "area" },
  [3202] = { n = "thunderstorm", k = "area" },
  [3175] = { n = "stone shower", k = "area" },
  [3200] = { n = "explosion", k = "area" },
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
-- old Turkish kind names in existing user configs (before the English translation)
local OLD_KIND = { tek = "single", alan = "area", yon = "line" }
for id, k in pairs(cfg.runes or {}) do
  local n = tonumber(id)
  if n then
    RUNES[n] = { n = "rune " .. n, k = OLD_KIND[k] or k }
  end
end
B.RUNES = RUNES

local function norm(words)
  -- 'exura sio "Name"' -> 'exura sio' (the parameter is not stored in the book)
  local w = tostring(words or ""):lower():gsub('%s*".*$', ""):gsub("^%s+", ""):gsub("%s+$", "")
  return w
end
B.norm = norm

-- non-attack spells (never cast by auto attack even if they look like group 1):
-- party spells (utori/utura mas sio), Wild Growth / field creation (exevo grav), food/arrows (exevo pan/con)
local function notAttack(w)
  return w:find("sio") ~= nil
    or w:find("^exevo grav") ~= nil
    or w:find("^exevo pan") ~= nil
    or w:find("^exevo con") ~= nil
end
B.notAttack = notAttack

-- guess from the words (corrected once server info arrives): wave/beam needs a direction, exevo ... area,
-- exori <element> single (Eldervale: "exori fury" area, "exori gran mas hur" area, "utori kor" single;
-- verified on the first casts)
local function guessKind(w)
  if notAttack(w) then
    return "?"
  end
  if w:find("^exevo") and (w:find(" hur$") or w:find(" lux$")) then
    return "line"
  end
  if
    w:find(" mas ")
    or w:find(" mas$")
    or w:find("^exevo")
    or w == "exori"
    or w == "exori gran"
    or w:find("^exori min")
  then
    return "area"
  end
  if w:find("^exori") or w:find("^utori") then
    return "single"
  end
  return "?"
end
-- standard Tibia spells: kind is certain (not changed by in-game voting; party hits used to skew the vote).
-- area: radius (around self). Custom words (exevo surge etc.) stay with guess + voting.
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
    return "single"
  end
  if SURE_AREA[w] then
    return "area", SURE_AREA[w]
  end
  if w:find("^exevo gran mas ") then
    return "area", 5 -- ultimate explosion / rage of the skies / hells core / eternal winter / wrath of nature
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
  if src == "list" then
    -- the server list is the most reliable source: re-enable if it was earlier taken as "noeffect"
    e.src = "list"
    if e.off == "noeffect" then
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
    e.manaPct, e.mana = info.manaPct, nil -- "95%": percent of max mana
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

------------------------------------------------------------ 1) client table
local function myVocs()
  local v = tonumber(P.me():getVocation()) or 0
  if v <= 0 then
    return {}
  end
  local base = ((v - 1) % 4) + 1 -- Eldervale 16 vocations: 1/5/9/13 MS ... (95_setup vocRole)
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
        }, "client")
        if e and gms and not e.gcdLearned then
          e.gcd = gms
        end
        n = n + 1
      end
    end
  end
  return n
end

------------------------------------------------------------ 2) "!spells" list
-- The format depends on the server. Recognized lines:
--   "  exura vita - Ultimate Healing : 160"   (TFS spellbook)  /  "Spells for Level 30" header
--   free-form lines like "exori vis (Energy Strike) lvl 12 mana 20": words + level/mana numbers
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
      addSpell(w, info, "list")
      n = n + 1
    elseif hdr then
      lvl = tonumber(hdr)
    else
      -- free-form: "exori vis (Energy Strike) lvl 12 mana 20"
      local fw = line:match("^%s*(ex%a+[%a ]-)%s*[%(%[,:]") or line:match("^%s*(ut%a+[%a ]-)%s*[%(%[,:]")
      if fw then
        addSpell(fw, {
          lvl = tonumber((lo:match("[^%a]lvl?%.?%s*:?%s*(%d+)") or lo:match("[^%a]level%s*:?%s*(%d+)") or "")),
          mana = tonumber((lo:match("mana%s*:?%s*(%d+)") or "")),
          name = line:match("%(([^%)]+)%)"),
        }, "list")
        n = n + 1
      end
    end
  end
  if n > 0 then
    B.listAt = os.time()
    P.log(string.format("Spell list read: %d spells", n), "booklist:" .. n)
  end
  return n
end

------------------------------------------------------------ 3) learning from cast spells
local finish -- below
-- key: words or "#itemId" (rune). Called when the bot or the user casts.
function B.noteCast(key, extra)
  local t = P.now()
  if B.cast then
    local old = B.cast
    B.cast = nil
    finish(old) -- the previous spell's window ends with the new one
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
    near = target and P.countMonsters(2, target) or 0, -- other monsters next to the target (single/area split)
    hits = {},
    my = P.copyPos(me:getPosition()),
  }
end

-- monsters losing hp right after the spell: 2+ -> area, only the target (with others next to it) -> single.
-- Melee strikes (exori ico) have no missile; checking missiles is not enough.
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

-- say a spell (other modules use this too: learning + shared gap)
function B.say(words)
  local key = norm(words)
  B.noteCast(key) -- record first: the server reply (cooldown/error) may arrive immediately
  B.lastSay = P.now()
  local e = B.entry(key)
  if e then
    e._last = B.lastSay
    -- group cooldown estimate (for custom spells without notices; a notice overwrites it)
    -- (only spells seen working at least once: unverified words must not delay real spells)
    if e.grp and ((e.ok or 0) > 0 or e.src == "list") then
      B.gcdUntil[e.grp] = math.max(B.gcdUntil[e.grp] or 0, B.lastSay + (e.gcd or B.DEF_GCD[e.grp] or 1000))
    end
  end
  say(words)
end

-- use a rune (target: a creature or myself)
-- Not in an open bag (bag closed) but seen before: use it like a hotkey
-- (g_game.useInventoryItemWith: position 0xFFFF; the server's own vBot healer uses it this way too).
-- If the server says "Sorry, not possible." it is treated as missing for 2 min.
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

-- error messages (TFS/OTX getReturnMessage texts)
-- Patterns are full sentence fragments: unrelated messages like "X advanced to Level 501" must not disable a spell.
local FAIL = {
  { "need to learn this spell", "unlearned" },
  { "vocation cannot use this spell", "vocation" },
  { "enough magic level", "ml" },
  { "magic level is too low", "ml" },
  { "your level is too low", "level" },
  { "do not have enough level", "level" },
  { "not have enough mana", "mana" },
  { "only use it on creatures", "target" },
  { "only use this rune on creatures", "target" },
  { "target is too far", "range" },
  { "out of reach", "range" },
  { "you are exhausted", "exhausted" },
  { "can only be consumed by", "vocation" }, -- potion vocation/level restriction (TFS 0.4: "...of level 80 or higher")
  { "can only be used by", "vocation" },
  { "sorry, not possible", "none" }, -- hotkey use: item not carried
}
P.on("text", function(_, text)
  local l = tostring(text or ""):lower()
  -- the !spells reply may arrive as a message (multi-line)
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
      if f[2] == "unlearned" or f[2] == "vocation" then
        e.off, e.offAt = f[2], os.time()
      elseif f[2] == "level" then
        e.off, e.offLvl = "level", me:getLevel()
      elseif f[2] == "ml" then
        e.off, e.offMl = "ml", me:getMagicLevel()
      elseif f[2] == "mana" then
        e.needMana, e.needManaAt = me:getMana() + 1, P.now()
      elseif f[2] == "none" and c.key:find("^#") then
        -- A movement failure can arrive just after a rune cast. Recheck the bag
        -- before treating a generic error as missing supplies for two minutes.
        local visible = e.rune and findItem(e.rune)
        local misses = (e.absentAt and P.now() - e.absentAt < 45000) and (e.absentN or 0) or 0
        e.absentN, e.absentAt = visible and 0 or misses + 1, P.now()
        local retry = visible and 3000 or (e.absentN == 1 and 6000 or (e.absentN == 2 and 18000 or 120000))
        e.noneUntil, e.have = P.now() + retry, visible and true or false
        -- the server may refuse hotkey use (closed bag): 57_bags opens the bag again and keeps it open;
        -- if the item is found there it is used from the bag, otherwise it really ran out
        B.reopenAt = P.now()
      elseif f[2] == "target" and not e.kindSure then
        e.kind, e.kindLearned = "single", true
      elseif f[2] == "exhausted" and e.grp then
        local now = P.now()
        B.gcdUntil[e.grp] = math.max(B.gcdUntil[e.grp] or 0, now + 1000) -- group busy: do not retry in vain
        -- group free but "exhausted": this spell's own cooldown is longer than assumed (8.6 has no cooldown
        -- notice) -> learn it from the time since its last GOOD cast (= cast with no error answer; a proven
        -- success is rare on Eldervale and was minutes old: the cooldown got inflated to 2 min).
        -- One "exhausted" alone may be a late answer to a rune/another spell: only a small nudge; two in a row
        -- are real. Good casts slowly shrink a guessed cooldown again (finish).
        local gGood = B.grpGoodAt[e.grp] or -1e9
        if e.goodAt and not e.cdLearned and now - gGood >= (e.gcd or B.DEF_GCD[e.grp] or 2000) then
          local max = cfg.maxCdMs or 120000
          e.exN = (e.exN or 0) + 1
          if e.exN >= 2 then
            e.cd = math.min(max, math.max(e.cd or 0, now - e.goodAt + 500))
          else
            e.cd = math.min(max, (e.cd or B.DEF_CD[e.grp] or 2000) + 250)
          end
          e.cdEx, e.cdProbe = true, 0
        end
      elseif f[2] == "range" and c.target then
        local d = P.dist(c.my, c.target)
        e.range = math.max(1, math.min(e.range or d, d - 1))
      end
      return
    end
  end
end)

-- a spell you typed yourself (the server also says successful spells): learn it
P.on("talk", function(name, _, mode, text)
  if mode ~= 1 or P.key(name) ~= P.myKey then
    return
  end
  local key = norm(text)
  local c = B.cast
  if c and c.key == key and P.now() - c.at < 400 then
    return -- said by the bot itself
  end
  local e = B.entry(key)
  if e or guessGroup(key) or key:find("^ut") then
    B.entry(key, true)
    B.noteCast(key)
  end
end)

-- you used a rune/potion by hand (on a creature or yourself): add it to the book if missing
-- on yourself: its effect (hp/mana gain) is learned in finish -> the auto profile uses it when needed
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
  -- no error answer = a good cast (the reference for cooldowns guessed from "exhausted")
  e.goodAt, e.exN = c.at, 0
  if e.grp then
    B.grpGoodAt[e.grp] = math.max(B.grpGoodAt[e.grp] or -1e9, c.at)
  end
  if e.cdEx and not e.cdLearned then
    e.cdProbe = (e.cdProbe or 0) + 1
    if e.cdProbe >= 10 then
      e.cdProbe = 0
      e.cd = (e.cd or 0) - 500
      if e.cd <= (B.DEF_CD[e.grp or 0] or 2000) then
        e.cd, e.cdEx = nil, nil
      end
    end
  end
  -- item used on yourself: hp/mana gain -> what it does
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
  -- proof of success: cooldown notice, missile, monster damage or mana drop
  -- (custom spells may send no notice)
  if c.cd or c.grp or c.missile or hasHit or c.manaDrop then
    e.ok, e.miss, e.silent = (e.ok or 0) + 1, 0, 0
    e.okAt = c.at
    if e.grp then
      B.grpOkAt[e.grp] = math.max(B.grpOkAt[e.grp] or -1e9, c.at)
    end
    if e.off == "noeffect" then
      e.off = nil
    end
    if c.cd and c.cd > 0 then
      e.cd, e.cdLearned = c.cd, true
    end
    if c.grp then
      -- A delayed group packet may belong to an earlier spell. Keep known categories distinct.
      local expected = not e.rune and (guessGroup(e.w) or (e.w:find("^exeta") and 3))
      if expected and c.grp ~= expected then c.grp, c.gcd = expected, e.gcd or 1000 end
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
    -- single/area vote (other members' hits may mix in: needs a 2-vote margin)
    if e.grp == 1 and not e.kindLearned and not e.rune and e.kind ~= "line" and c.target then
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
        e.kind, e.kindLearned = "area", true
      elseif (e.tv or 0) - (e.av or 0) >= 2 then
        e.kind, e.kindLearned = "single", true
      end
    end
  else
    -- an attack spell cast at the target leaves no trace repeatedly (no hit/missile/mana): silently failing.
    -- Do not let the "strongest" pick get stuck waiting: drop it for a while, retry after retryMin.
    -- EXCEPT spells from the server list (built-in / !spells): Eldervale sends no cooldown packets, mana arrives
    -- as a percent and monster HP is very high -> a real spell leaves no trace either; turning it off left no attack.
    if e.grp == 1 and c.target and not c.key:find("^#") and e.src ~= "list" then
      e.silent = (e.silent or 0) + 1
      if e.silent >= (cfg.silentMax or 5) then
        e.off, e.offAt, e.silent = "noeffect", os.time(), 0
        P.log("Auto: " .. (e.w or c.key) .. " has no effect, will not be cast for a while", "book:silent")
      end
    end
    if B.cdSeen and not c.key:find("^#") and e.src ~= "list" then
      -- a spell in the server's !spells list is real: custom spells may send no cooldown notice
      e.miss = (e.miss or 0) + 1
      if e.miss >= 2 then
        e.off, e.offAt = "noeffect", os.time()
      end
    end
  end
end

-- can a disabled spell be retried (after a level/ml gain; unlearned: after retryMin)
function B.usable(e)
  if not e.off then
    return true
  end
  local me = P.me()
  if e.off == "level" and me:getLevel() > (e.offLvl or 0) then
    e.off = nil
  elseif e.off == "ml" and me:getMagicLevel() > (e.offMl or 0) then
    e.off = nil
  elseif
    (e.off == "unlearned" or e.off == "vocation" or e.off == "nostate" or e.off == "noeffect")
    and os.time() - (e.offAt or 0) > (cfg.retryMin or 30) * 60
  then
    e.off = nil
  end
  return e.off == nil
end

-- vocation: the in-game vocation (Eldervale 16 vocations, same as 95_setup), else the config role
function B.myRole()
  local v = tonumber(P.me():getVocation()) or 0
  if v > 0 then
    return ({ "sorcerer", "druid", "paladin", "knight" })[((v - 1) % 4) + 1]
  end
  return nil
end

-- built-in vocation list (54_spelllist): level/mana from here; "!spells" not needed
function B.loadBuiltin()
  if cfg.builtin == false or type(P.SPELL_LISTS) ~= "table" then
    return 0
  end
  -- vocation: from the game; if the 8.6 protocol does not send it (0), the config role (Party tab)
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
      "Auto profile: %s (vocation %s), %d spells, level %d",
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

-- summary: "single 3, area 2, heal 2, support 1, rune 2, off 1"
function B.summary()
  local s, a, h, d, r, off = 0, 0, 0, 0, 0, 0
  for _, e in pairs(book) do
    if not B.usable(e) then
      off = off + 1
    elseif e.rune then
      r = r + 1
    elseif e.grp == 1 then
      if e.kind == "area" or e.kind == "line" then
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
    "single %d, area %d, heal %d, support %d, rune %d%s",
    s,
    a,
    h,
    d,
    r,
    off > 0 and (", off " .. off) or ""
  )
end

-- dump to the console (debugging: Party.Book.dump())
function B.dump()
  local keys = {}
  for k in pairs(book) do
    table.insert(keys, k)
  end
  table.sort(keys)
  info("[Party] Spell book (" .. P.myName .. "): " .. B.summary())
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
        e.off and (" | OFF: " .. e.off) or ""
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
    B.loadBuiltin() -- the vocation may not have arrived yet at load time
  end
  -- "!spells" once at session start (config profile.askSpells; off by default)
  if not B.asked and (cfg.askSpells or "") ~= "" and t - (B.bootAt or t) >= (cfg.askDelayMs or 4000) then
    B.asked, B.askedAt = true, t
    say(cfg.askSpells)
  end
  B.bootAt = B.bootAt or t
  -- known runes I carry go into the book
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
        -- may be in a closed bag (seen before): assume present until "Sorry, not possible" arrives
        if found and (e.noneUntil or 0)>t+3000 then e.noneUntil=t+3000 end
        e.have = found or (e.noneUntil or 0) <= t
      elseif book[key] then
        book[key].have = false
      end
    end
    -- items learned by hand (ids not in the list, like the server's mana rune)
    for _, e in pairs(book) do
      if e.rune and not RUNES[e.rune] then
        local found = findItem(e.rune) ~= nil
        if found then
          seenItems[tostring(e.rune)] = true
        end
        if found and (e.noneUntil or 0)>t+3000 then e.noneUntil=t+3000 end
        e.have = found or (seenItems[tostring(e.rune)] and (e.noneUntil or 0) <= t) or false
      end
    end
  end
end)
