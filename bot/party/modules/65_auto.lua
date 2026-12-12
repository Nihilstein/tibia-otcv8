-- Auto profile: every character runs itself (55_book: vocation list + learned entries).
-- Item order (own gap, does not wait for spells): hp < healRuneHp heal rune, hp < potHp health potion,
--   mana < manaPct mana potion / mana rune (an item you used by hand once is learned too).
-- Spell order (gap ms): self heal -> utamo vita (shield: mage/druid always, paladin 30%) -> haste ->
--   taunt (exeta, knight) -> attack: 1 monster single target, areaMin+ monsters area (turns for wave/beam if aligned)
--   -> buff (self: utito/bless/tempo; party: "... mas sio" when a member is near) -> recovery (utura).
-- The druid's party heal (sio / mass) is in 50_heal. Buff/taunt/haste with a 60_spells rule are left to it.
-- The leader does it too (profile.leader = false: followers only). Casts even with other players around (user request).
local P = Party
if not P.isMember then
  return
end
local cfg = P.cfg.profile or {}
local B = P.Book
if not B or cfg.enabled == false or (P.isLeader and cfg.leader == false) then
  if not P.isLeader then
    P.warn(
      not B and "Auto profile not running: spell book (55_book) failed to load" or "Auto profile off (profile.enabled)"
    )
  end
  return
end
local A = { status = "" }
P.Auto = A

local DEF_CD = { [1] = 2000, [2] = 1000, [3] = 2000 }

-- "Edit config" writes every setting to the file: old defaults stay frozen there. User rule
-- (UH/MR at 99%, heal spells under heavy damage): old default values are migrated to the new defaults.
do
  local OLD =
    { healRuneHp = { 40, 50 }, manaPct = { 50, 60 }, healHigh = { 80 }, healLow = { 50 }, singleRange = { 4 } }
  local NEW = { healRuneHp = 99, manaPct = 99, healHigh = 60, healLow = 60, singleRange = 7 }
  for k, olds in pairs(OLD) do
    for _, v in ipairs(olds) do
      if cfg[k] == v then
        cfg[k] = NEW[k]
      end
    end
  end
end

-- ready?; if not, the reason (panel/console diagnostics)
local function ready(e, t)
  if not B.usable(e) then
    return false, "off:" .. tostring(e.off)
  end
  local me = P.me()
  if e.lvl and not e.rune and me:getLevel() < e.lvl then
    return false, "level " .. me:getLevel() .. "<" .. e.lvl
  end
  if e.needMana and me:getMana() < e.needMana then
    if t - (e.needManaAt or -1e9) < (cfg.needManaMs or 5000) then
      return false, "mana " .. me:getMana() .. "<" .. e.needMana
    end
    e.needMana = nil -- a guess from one "not enough mana": try again (percent mana never reaches it)
  end
  if e.mana and not e.rune and not P.hasMana(e.mana) then
    return false, "mana " .. me:getMana() .. "<" .. e.mana
  end
  if e.manaPct and P.manaPercent() < e.manaPct then
    return false, "mana %" .. P.manaPercent() .. "<" .. e.manaPct
  end
  if t - (e._last or -1e9) < (e.cd or DEF_CD[e.grp or 0] or 2000) then
    return false, "exhausted"
  end
  if e.grp and (B.gcdUntil[e.grp] or 0) > t then
    return false, "group cooldown"
  end
  if e.rune and e.have ~= true then
    return false, "no item"
  end
  return true
end
A.ready = ready

-- words with a 60_spells rule: that category (buff/taunt/haste) is left to the rules
local ruled = {}
do
  local sc = P.cfg.spells or {}
  for _, list in ipairs({ sc.all or {}, sc[P.role] or {} }) do
    for _, r in ipairs(list) do
      if type(r.spell) == "string" then
        ruled[B.norm(r.spell)] = true
      end
    end
  end
end
local hasteRuled = false
for w in pairs(ruled) do
  hasteRuled = hasteRuled or (w:find("^utani") ~= nil)
end

local function isSelfHeal(e)
  if e.grp ~= 2 then
    return false
  end
  if e.selfHeal then
    return true
  end
  local w = e.w or ""
  return w:find("^exura") ~= nil and not w:find("sio") and not w:find(" mas")
end

-- category of a book entry (from the words / item kind)
local function category(e)
  local w = e.w or ""
  if e.rune then
    if e.kind == "potheal" or e.kind == "potmana" then
      return e.kind
    elseif e.kind == "heal" or e.grp == 2 then
      return "healrune"
    elseif e.kind == "area" then
      return "arune"
    end
    return "srune"
  end
  if w:find('"') then
    return nil
  end
  if w == "utamo vita" then
    return "shield"
  elseif w:find("^utani") and w:find("hur") then
    return "haste"
  elseif w:find("^exeta") then
    return "taunt"
  elseif w:find("mas sio$") then
    return "party"
  elseif w:find("^utito") or w:find("^utamo tempo") or w:find(" bless$") then
    return "buff"
  elseif w:find("^utura") then
    return "recov"
  elseif isSelfHeal(e) then
    return "heal"
  elseif e.grp == 1 and not B.notAttack(w) then
    return (e.kind == "area" or e.kind == "line") and e.kind or "single"
  end
  return nil
end
A.category = category

local function byPower(a, b)
  if (a.pow or 0) ~= (b.pow or 0) then
    return (a.pow or 0) > (b.pow or 0)
  end
  if (a.lvl or 0) ~= (b.lvl or 0) then
    return (a.lvl or 0) > (b.lvl or 0)
  end
  return (a.mana or 0) > (b.mana or 0)
end

local function sight(a, b)
  local ok, res = pcall(g_map.isSightClear, a, b)
  return not ok or res ~= false
end

-- wave/beam: is the target in a straight line (side offset <= 1), which direction to turn
local function lineDir(my, tp)
  local dx, dy = tp.x - my.x, tp.y - my.y
  if math.abs(dx) >= math.abs(dy) and math.abs(dy) <= 1 and dx ~= 0 then
    return dx > 0 and 1 or 3
  end
  if math.abs(dy) > math.abs(dx) and math.abs(dx) <= 1 then
    return dy > 0 and 2 or 0
  end
  return nil
end

local function state(fn)
  if type(fn) ~= "function" then
    return nil
  end
  local ok, res = pcall(fn)
  return ok and res == true
end

-- haste/shield: if the state did not come after casting (3 times) the spell does not work -> off for retryMin
local verify = nil
local function act(e, t, target, what, check)
  if e.rune then
    if not B.useRune(e.rune, target) then
      e.have = false
      return false
    end
  else
    B.say(e.w)
  end
  if check then
    verify = { e = e, at = t, fn = check }
  end
  A.status, A.at, A.actAt = what .. ": " .. (e.w or "?"), t, t
  P.log("Auto " .. A.status, "auto:" .. what, 15000)
  return true
end

local function best(list)
  table.sort(list, byPower)
  return list[1]
end

-- is an online party member nearby (7 sqm) (for the party buff)
local function mateNear(my)
  for _, m in ipairs(P.members) do
    if m.key ~= P.myKey then
      local c = P.creatureOf(m.key)
      local cp = c and not c:isDead() and c:getPosition()
      if cp and cp.z == my.z and P.dist(cp, my) <= 7 then
        return true
      end
    end
  end
  return false
end

P.every("auto", 100, function(t)
  local me = P.me()
  local my = me:getPosition()
  if not my then
    return
  end
  local hp, mp = P.hpPercent(me), P.manaPercent()
  local role = B.myRole() or P.role

  -- haste/shield verification
  if verify and t - verify.at > 1200 then
    local e = verify.e
    if state(verify.fn) == false then
      e.stateMiss = (e.stateMiss or 0) + 1
      if e.stateMiss >= 3 then
        e.off, e.offAt, e.stateMiss = "nostate", os.time(), 0
        P.log("Auto: " .. (e.w or "?") .. " has no effect, retry in " .. (cfg.retryMin or 30) .. " min", "auto:off")
      end
    else
      e.stateMiss = 0
    end
    verify = nil
  end

  local L = {}
  local C = {} -- category -> { e, ready, own (ms left of its own cooldown) }: ready + only cooling down
  local why = {} -- category -> reason of the lowest-level entry that is not ready (console diagnostics)
  for _, e in pairs(B.book) do
    local cat = category(e)
    if cat then
      local ok, reason = ready(e, t)
      if ok or reason == "exhausted" or reason == "group cooldown" then
        C[cat] = C[cat] or {}
        local own = (e._last or -1e9) + (e.cd or DEF_CD[e.grp or 0] or 2000) - t
        table.insert(C[cat], { e = e, ready = ok == true, own = math.max(0, own) })
      end
      if ok then
        L[cat] = L[cat] or {}
        table.insert(L[cat], e)
      elseif not e.rune and (not why[cat] or (e.lvl or 0) < (why[cat].lvl or 0)) then
        why[cat] = { lvl = e.lvl, text = (e.w or "?") .. ": " .. reason }
      end
    end
  end
  local function has(cat)
    return L[cat] ~= nil and #L[cat] > 0
  end
  local ctl = P.ctl()
  local pz = isInPz()
  local att = g_game.getAttackingCreature()
  local tp = att and not att:isDead() and att:getPosition() or nil
  if tp and tp.z ~= my.z then
    tp = nil
  end
  local near = P.countMonsters(cfg.areaRange or 3)
  local fight = tp ~= nil or P.countMonsters(5) > 0

  -- one action at a time: the server's answer (error text) must arrive before the next action, otherwise a late
  -- "exhausted" is booked on the wrong spell
  if t - (A.actAt or -1e9) < (cfg.actGapMs or 300) then
    return
  end
  -- 1) items (own gap)
  if t - (A.itemAt or -1e9) >= (cfg.itemGap or 1000) then
    local e, what
    -- both needed: low hp (< potHp) -> UH first; otherwise they take turns (with mana always below 99% and
    -- below hp, "lower percent first" starved UH: the tank never used it)
    local uh = hp < (cfg.healRuneHp or 99) and has("healrune")
    local mr = mp < (cfg.manaPct or 99) and has("potmana")
    if uh and (not mr or hp < (cfg.potHp or 50) or A.lastItem ~= "uh") then
      e, what = best(L.healrune), "heal rune"
    elseif hp < (cfg.potHp or 50) and has("potheal") then
      e, what = best(L.potheal), "health potion"
    elseif mr then
      e, what = best(L.potmana), "mana"
    elseif uh then
      e, what = best(L.healrune), "heal rune"
    end
    if e and act(e, t, me, what) then
      A.itemAt = t
      A.lastItem = (what == "heal rune") and "uh" or (what == "mana") and "mr" or A.lastItem
      return
    end
  end

  if t - B.lastSay < (cfg.gap or 250) then
    return
  end

  -- 2) own hp
  if hp < (cfg.healHigh or 80) and has("heal") then
    table.sort(L.heal, byPower)
    act(hp < (cfg.healLow or 50) and L.heal[1] or L.heal[#L.heal], t, me, "heal")
    return
  end

  -- 3) magic shield
  local shieldHp = (cfg.shield or {})[role or ""]
  if shieldHp and hp < shieldHp and has("shield") and state(hasManaShield) ~= true then
    act(best(L.shield), t, me, "shield", hasManaShield)
    return
  end

  -- 4) haste
  local hasted = state(hasHaste) == true
  if not hasted and not hasteRuled and has("haste") then
    act(best(L.haste), t, me, "haste", hasHaste)
    return
  end

  -- 5) taunt (knight): monster next to me
  if ctl.exeta ~= false and not pz and has("taunt") and P.countMonsters(cfg.tauntRange or 2) > 0 then
    local list = {}
    for _, e in ipairs(L.taunt) do
      if not ruled[e.w] then
        table.insert(list, e)
      end
    end
    if #list > 0 then
      act(best(list), t, nil, "taunt")
      return
    end
  end

  local waiting = nil -- waiting for the strongest attack spell (diagnostics)
  -- 6) attack (user rule): no single/area split; the strongest ready spell for the level is spammed.
  -- Waves/beams (exevo * hur/lux) are off by default (enable with profile.waves = true).
  if ctl.attack ~= false and not pz then
    local d = tp and P.dist(my, tp) or 99
    local clear = tp ~= nil and sight(my, tp)
    local min = cfg.areaMin or 2
    local function tryLine()
      local ld = tp and lineDir(my, tp)
      if cfg.waves and has("line") and ld and d <= 5 then
        if me:getDirection() ~= ld then
          g_game.turn(ld)
        end
        return act(best(L.line), t, att, "wave")
      end
      return false
    end
    local function tryAreaRune()
      return has("arune")
        and clear
        and d <= (cfg.runeRange or 7)
        and P.countMonsters(cfg.runeArea or 2, tp) >= min
        and act(best(L.arune), t, att, "area rune")
    end
    local function trySingleRune()
      return has("srune") and clear and d <= (cfg.runeRange or 7) and act(best(L.srune), t, att, "rune")
    end
    -- area: min+ monsters within the spell's own radius (UE 5, exori 1, unknown areaRange)
    -- (followers are 3-5 sqm behind the leader in formation: a fixed 3 sqm count never cast UE)
    -- true: cast, or waiting for the strongest (buffs may still be cast)
    -- user rule: no single/area split; spam the STRONGEST attack spell for the level.
    -- On cooldown for at most waitBestMs: WAIT for it (no weaker spell in between); longer: the next one.
    -- No spell -> rune.
    local function attack()
      -- ONE spell: the strongest attack spell the character can use (level ok, not refused by the server).
      -- Cooling down / no mana / out of range -> WAIT for it; weaker spells are never cast in between
      -- (8.6: "exhausted" is shared by all attack spells, so falling back only walked down the list).
      -- Only a real long cooldown (more than waitBestMs left) lets the next one through.
      local all = {}
      for _, e in pairs(B.book) do
        local cat = category(e)
        if (cat == "single" or cat == "area") and not e.rune then
          local ok, reason = ready(e, t)
          if ok or not (reason:find("^off:") or reason:find("^level ")) then
            local own = (e._last or -1e9) + (e.cd or DEF_CD[e.grp or 0] or 2000) - t
            table.insert(all, { e = e, cat = cat, ready = ok == true, own = math.max(0, own) })
          end
        end
      end
      table.sort(all, function(a, b)
        return byPower(a.e, b.e)
      end)
      -- a target in range: single target spells, and area spells whose kind is only guessed from the words
      -- (Eldervale custom "exevo judgement" hits the target: guessed area, it was skipped for exevo mas san)
      local function inRange(e)
        return tp and clear and d <= (e.range or cfg.singleRange or 7)
      end
      local waitMs = cfg.waitBestMs or 10000
      for _, x in ipairs(all) do
        local fits
        if x.cat == "area" then
          fits = P.countMonsters(x.e.radius or cfg.areaRange or 3) >= 1 or (not x.e.kindSure and inRange(x.e))
        else
          fits = inRange(x.e)
        end
        if x.own <= waitMs then
          if fits and x.ready then
            return act(x.e, t, x.cat ~= "area" and att or nil, x.cat)
          end
          if fits then
            return false, "waiting for " .. (x.e.w or "?")
          end
          break -- out of its range: runes below, never a weaker spell
        end
      end
      -- no usable attack spell (low level) or the target is out of its range: runes
      local cluster = tp and P.countMonsters(cfg.runeArea or 2, tp) or 0
      if (near >= min or cluster >= min) and (tryAreaRune() or tryLine()) then
        return true
      end
      if not tp then
        return false
      end
      return trySingleRune() or tryLine()
    end
    local acted
    acted, waiting = attack()
    if acted then
      return
    end
  end

  -- 7) buff (in combat)
  if fight and not pz then
    local list = {}
    for _, e in ipairs(L.buff or {}) do
      local w = e.w
      local mode = true
      if w == "utito tempo" then
        mode = hp >= 60 -- attack mode: while hp is good
      elseif w:find("^utamo tempo") then
        mode = hp < 60 -- defense mode: while hp is low
      end
      if not ruled[w] and mode and t - (e._last or -1e9) >= math.max(e.cd or 0, cfg.buffSelfMs or 10000) then
        table.insert(list, e)
      end
    end
    if #list > 0 then
      act(best(list), t, me, "buff")
      return
    end
    if has("party") and mateNear(my) then
      for _, e in ipairs(L.party) do
        if not ruled[e.w] and t - (e._last or -1e9) >= math.max(e.cd or 0, cfg.buffPartyMs or 120000) then
          act(e, t, me, "party buff")
          return
        end
      end
    end
    if has("recov") then
      act(best(L.recov), t, me, "recovery")
      return
    end
  end

  -- diagnostics: short on the panel, details in the console
  local n = 0
  for _ in pairs(B.book) do
    n = n + 1
  end
  local extra = ""
  if not hasted and why.haste then
    extra = extra .. " | haste " .. why.haste.text
  elseif not hasted and not has("haste") and not hasteRuled then
    extra = extra .. " | no haste spell"
  end
  for _, k in ipairs({ "single", "area" }) do
    if why[k] and not has(k) then
      extra = extra .. " | " .. why[k].text
    end
  end
  if n == 0 then
    A.idle = "no spell list (vocation?)"
  elseif waiting then
    A.idle = waiting
  elseif pz then
    A.idle = "protection zone (PZ)"
  elseif ctl.attack == false then
    A.idle = "auto attack off"
  elseif not tp and near == 0 then
    A.idle = "no target"
  else
    A.idle = string.format("target %s, no spell ready", tp and (P.dist(my, tp) .. " sqm") or "-")
  end
  P.log("Auto waiting: " .. A.idle .. extra, "auto:idle", 20000)
end)

P.on("beforeWrite", function(st)
  st.au = (A.at and P.now() - A.at < 5000) and A.status or (A.idle and ("waiting, " .. A.idle)) or nil
end)
