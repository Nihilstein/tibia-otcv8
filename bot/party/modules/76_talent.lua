-- Hidden talent (Eldervale): a random object in a hunting area shows "Do you see me?" above it; using it
-- (right click) gives a talent point - to EACH character. Whoever sees the text first shares its position
-- (state.ht); every member walks next to it and uses the top thing of that tile once. Done positions are kept
-- per character (P.store.talentsDone). While busy: followers stop following, the roamer waits.
-- Never in a protection zone; the leader is only walked while the roamer is on (else it just uses a talent it
-- stands next to); followers only go for talents within cfg.leash tiles of the leader (following comes first).
-- UNVERIFIED: which event carries the text on Eldervale (animated text / static text / talk with position) and the
-- reward message: all three are listened to; unknown talent texts are written to the console once.
local P = Party
local cfg = P.cfg.talent or {}
if not P.isMember or cfg.enabled == false then
  return
end

local T = { status = "", busy = false, list = {}, tries = {}, startAt = {}, skip = {} }
P.Talent = T
P.store.talentsDone = type(P.store.talentsDone) == "table" and P.store.talentsDone or {}
local done = P.store.talentsDone

local PAT = cfg.texts or { "do you see me" }
local function matches(text)
  local l = tostring(text or ""):lower()
  for _, p in ipairs(PAT) do
    if l:find(p, 1, true) then
      return true
    end
  end
  return false
end

local function posOk(p)
  return type(p) == "table" and type(p.x) == "number" and type(p.y) == "number" and type(p.z) == "number"
end

local function found(pos, how)
  if not posOk(pos) then
    return
  end
  local key = P.posKey(pos)
  if done[key] or T.list[key] then
    return
  end
  T.list[key] = { pos = { x = pos.x, y = pos.y, z = pos.z }, at = P.now() }
  P.log(string.format("Hidden talent at %d,%d,%d (%s)", pos.x, pos.y, pos.z, how), "talent:" .. key, 0)
end
T.found = found

local function thingPos(thing)
  local ok, pos = pcall(function()
    return thing:getPosition()
  end)
  return ok and pos or nil
end

if onAnimatedText then
  onAnimatedText(function(thing, text)
    if matches(text) then
      found(thingPos(thing), "text")
    end
  end)
end
if onStaticText then
  onStaticText(function(thing, text)
    if matches(text) then
      found(thingPos(thing), "text")
    end
  end)
end
P.on("talk", function(_, _, _, text, _, pos)
  if pos and matches(text) then
    found(pos, "talk")
  end
end)

-- reward / area counter messages: the one in progress is done; "talent" texts go to the console (format unknown)
P.on("text", function(_, text)
  local l = tostring(text or ""):lower()
  if not l:find("talent", 1, true) then
    return
  end
  P.log("Talent message: " .. tostring(text), "talent:msg:" .. l, 60000)
  local got, total = l:match("(%d+)%s*/%s*(%d+)")
  if got then
    T.area = got .. "/" .. total
  end
  if T.cur and T.usedAt and P.now() - T.usedAt < 3000 then
    done[T.cur] = os.time()
    T.list[T.cur] = nil
  end
end)

-- share with the others
P.on("beforeWrite", function(st)
  local ht = {}
  for _, v in pairs(T.list) do
    ht[#ht + 1] = v.pos
  end
  st.ht = #ht > 0 and ht or nil
end)
P.on("peerState", function(_, s)
  if type(s.ht) == "table" then
    for _, p in ipairs(s.ht) do
      found(p, "party")
    end
  end
end)

local function enabled()
  local c = P.ctl()
  return c.talent ~= false and c.mode ~= "stop"
end

local function drop(status)
  T.cur, T.busy, T.status = nil, false, status or ""
end

P.every("talent", 250, function(t)
  local me = P.me()
  local my = me and me:getPosition()
  if not my or not enabled() then
    return drop()
  end
  -- protection zone (teleport room, town): hidden talents are in hunting areas; never walk around in there
  if isInPz() then
    return drop()
  end
  -- the leader is played by hand: the bot never walks it (only the roamer does). Next to a talent it is used.
  local F = P.Follow
  local walkOk = true
  local lead
  if P.isLeader then
    walkOk = P.ctl().roam == true and not (F and F.lastKeyAt and t - F.lastKeyAt < (cfg.leaderIdleMs or 3000))
  else
    local a = P.memberInfo(P.leaderKey)
    lead = a and a.pos
  end
  local keep = (cfg.keepMin or 30) * 60000
  local best, bestKey
  for key, v in pairs(T.list) do
    if done[key] or t - v.at > keep then
      T.list[key] = nil
    elseif
      (T.skip[key] or 0) < t
      and v.pos.z == my.z
      and P.dist(my, v.pos) <= (walkOk and (cfg.range or 30) or 1)
      -- following comes first: only talents near the leader (it left through a portal / walked on -> follow)
      and (not lead or (lead.z == v.pos.z and P.dist(lead, v.pos) <= (cfg.leash or 12)))
    then
      if not best or P.dist(my, v.pos) < P.dist(my, best.pos) then
        best, bestKey = v, key
      end
    end
  end
  if not best then
    return drop()
  end
  if T.cur ~= bestKey then
    T.cur = bestKey
    T.startAt[bestKey] = T.startAt[bestKey] or t
  end
  T.busy = true
  T.status = "Hidden talent " .. bestKey
  if P.dist(my, best.pos) <= 1 then
    if t - (T.usedAt or -1e9) < (cfg.useGapMs or 700) then
      return
    end
    local tries = T.tries[bestKey] or 0
    if tries >= (cfg.maxTries or 8) then
      -- one right click is not always taken: spam it; no reward message -> done after maxTries uses
      done[bestKey], T.list[bestKey] = os.time(), nil
      P.log("Hidden talent " .. bestKey .. ": used, done", "talent:done:" .. bestKey, 0)
      return drop()
    end
    local tile = g_map.getTile(best.pos)
    local thing = tile and tile:getTopUseThing()
    if thing then
      T.tries[bestKey], T.usedAt = tries + 1, t
      g_game.use(thing)
    end
    return
  end
  if t - T.startAt[bestKey] > (cfg.giveUpMs or 30000) then
    T.skip[bestKey], T.startAt[bestKey] = t + 300000, nil -- unreachable: try again in 5 min
    P.log("Hidden talent " .. bestKey .. ": cannot reach it", "talent:far:" .. bestKey, 0)
    return drop()
  end
  -- a free tile next to it (members stand around it too); none free -> as close as possible
  local spot, sd
  for dx = -1, 1 do
    for dy = -1, 1 do
      if dx ~= 0 or dy ~= 0 then
        local p = { x = best.pos.x + dx, y = best.pos.y + dy, z = best.pos.z }
        local tile = g_map.getTile(p)
        if tile and tile:isWalkable(false) and (not sd or P.dist(my, p) < sd) then
          spot, sd = p, P.dist(my, p)
        end
      end
    end
  end
  if F and F.goTo then
    F.goTo(t, spot or best.pos, { precision = spot and 0 or 1 })
  end
end)
