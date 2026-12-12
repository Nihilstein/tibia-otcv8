-- Rule-based spell engine (buff, exeta, recovery...). config.json > spells.<role> list, in order:
-- spell, every(ms repeat), mana, level, flag(leader flag: buffs/exeta), group(client cd group),
-- combat(monster nearby/in combat), notCombat, hpBelow/hpAbove, manaBelow/manaAbove (%),
-- monstersMin/monstersMax + range, exclusive(only one active per group) + switchDelay,
-- anyOf={...} (any one of the conditions inside is enough), allowPz.
local P = Party
local SC = P.cfg.spells
if not P.isMember then
  return
end

local rules = {}
for _, r in ipairs(SC.all or {}) do
  table.insert(rules, r)
end
for _, r in ipairs(SC[P.role] or {}) do
  table.insert(rules, r)
end
if #rules == 0 then
  return
end

local lastSpell = 0
local excl = {} -- exclusive -> {spell, at}
local pending = nil -- last cast rule (for the failure message)

-- "exhausted / not enough mana" -> retry after 1 s
P.on("text", function(_, text)
  if not pending or P.now() - pending.at > 700 then
    return
  end
  local l = text:lower()
  if l:find("exhaust") or l:find("enough mana") or l:find("cannot") or l:find("not possible") then
    pending.rule._last = P.now() - (pending.rule.every or 0) + 1000
    pending = nil
  end
end)

local function check(c, r, ctx)
  local range = r.range or 5
  if c.hpBelow and ctx.hp >= c.hpBelow then
    return false
  end
  if c.hpAbove and ctx.hp < c.hpAbove then
    return false
  end
  if c.manaBelow and ctx.mp >= c.manaBelow then
    return false
  end
  if c.manaAbove and ctx.mp < c.manaAbove then
    return false
  end
  if c.monstersMin and P.countMonsters(range) < c.monstersMin then
    return false
  end
  if c.monstersMax and P.countMonsters(range) > c.monstersMax then
    return false
  end
  if c.combat and not (isInFight() or P.countMonsters(range) > 0) then
    return false
  end
  if c.notCombat and (isInFight() or P.countMonsters(range) > 0) then
    return false
  end
  return true
end

local function anyOf(list, r, ctx)
  for k, v in pairs(list) do
    if check({ [k] = v }, r, ctx) then
      return true
    end
  end
  return false
end

local function ready(r, t, ctl, ctx)
  if r.enabled == false then
    return false
  end
  if r.flag and not ctl[r.flag] then
    return false
  end
  if r.level and ctx.lvl < r.level then
    return false
  end
  local B = P.Book
  if B then
    -- vocation list: a rule whose spell is above our level / disabled waits (e.g. exeta max res)
    local e = B.entry(B.norm(r.spell))
    if e and ((e.lvl and ctx.lvl < e.lvl) or not B.usable(e)) then
      return false
    end
  end
  if r.mana and not P.hasMana(r.mana) then
    return false
  end
  if t - (r._last or -1e9) < (r.every or 1000) then
    return false
  end
  if r.exclusive then
    local e = excl[r.exclusive]
    if e and e.spell ~= r.spell and t - e.at < (r.switchDelay or 2000) then
      return false
    end
  end
  if not r.allowPz and ctx.pz then
    return false
  end
  if r.group and P.groupCooldown(r.group) then
    return false
  end
  if not check(r, r, ctx) then
    return false
  end
  if r.anyOf and not anyOf(r.anyOf, r, ctx) then
    return false
  end
  return true
end

P.every("spells", 200, function(t)
  if t - lastSpell < (SC.globalGap or 350) or (P.Book and t - P.Book.lastSay < (SC.globalGap or 350)) then
    return
  end
  local me = P.me()
  local ctx = { hp = P.hpPercent(me), mp = P.manaPercent(), mana = me:getMana(), lvl = me:getLevel(), pz = isInPz() }
  local ctl = P.ctl()
  for _, r in ipairs(rules) do
    if r.spell and ready(r, t, ctl, ctx) then
      if P.Book then
        P.Book.say(r.spell) -- book: cooldown/group/mana is learned
      else
        say(r.spell)
      end
      r._last, lastSpell = t, t
      if r.exclusive then
        excl[r.exclusive] = { spell = r.spell, at = t }
      end
      pending = { rule = r, at = t }
      return
    end
  end
end)
