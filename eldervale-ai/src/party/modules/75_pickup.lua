-- Box / Orb pickup (picked up by stepping on it; ids from the old V4.4.10 code: 32612 Box, 35575 Orb).
-- Everyone publishes the Box/Orbs on their screen (radius) and the path length to them; the owner is computed
-- the same way on everyone:
--   1) leader (pickup.leader): if reachable and not walking manually (no key in the last leaderIdleMs)
--   2) otherwise the nearest follower that can reach it (ties: config member order)
-- Off: ctl.pickup = false, STOP/SPREAD mode, protection zone (PZ).
local P = Party
local cfg = P.cfg.pickup
local K = { status = "", busy = false }
P.Pickup = K

local IDS = {}
for _, id in ipairs(cfg.ids or {}) do
  IDS[tonumber(id) or -1] = true
end

local function enabled()
  local c = P.ctl()
  return P.isMember and c.pickup ~= false and c.mode ~= "stop" and c.mode ~= "spread" and not isInPz()
end

-- Is the leader walking manually (keys / map click)
local function leaderBusy(t)
  if not P.isLeader then
    return false
  end
  local F = P.Follow
  if F and F.lastKeyAt and t - F.lastKeyAt < cfg.leaderIdleMs then
    return true
  end
  local me = P.me()
  local botWalk = (P.Roam and P.Roam.target) or t - (K.walkAt or -1e9) <= 1000 -- Roam/we started the walk
  return not K.target and not botWalk and (me:isWalking() or me:isAutoWalking())
end

local function hasItem(pos)
  local tile = g_map.getTile(pos)
  if not tile then
    return nil
  end
  for _, it in ipairs(tile:getItems() or {}) do
    local id = it:getId()
    if IDS[id] then
      return id
    end
  end
  return nil
end

-- Box/Orb on screen -> { [key] = {pos, cost} } (cost = path length, unreachable -> absent)
local seen = {}
local firstSeen = {}
local function scan(my)
  local found = {}
  local r = cfg.radius
  for dx = -r, r do
    for dy = -r, r do
      local p = { x = my.x + dx, y = my.y + dy, z = my.z }
      -- don't go for items on a stairs/learned-portal tile (stepping on it changes floor/place)
      if hasItem(p) and not (P.Follow and P.Follow.isUnsafe and P.Follow.isUnsafe(p, true)) then
        local cost
        if dx == 0 and dy == 0 then
          cost = 0
        else
          local path = P.Follow.path(my, p, cfg.maxPath, { ignoreCreatures = true })
          cost = path and #path or nil
        end
        if cost then
          found[P.posKey(p)] = { pos = p, cost = cost }
        end
      end
    end
  end
  return found
end

-- same result on everyone: leader (if available) > shortest path > member order
local order = {}
for i, m in ipairs(P.members) do
  order[m.key] = i
end
local function ownerOf(key, myCost, t)
  local best, bestCost, bestRank
  -- claim: a candidate already heading to that item gets a 3-tile advantage (so the choice doesn't flip-flop)
  local function consider(mkey, cost, available, claim)
    if not cost or not available then
      return
    end
    if claim == key then
      cost = cost - 3
    end
    if mkey == P.leaderKey and cfg.leader then
      best, bestCost, bestRank = mkey, -1, 0 -- the leader always wins if it can reach it
      return
    end
    if bestCost == -1 then
      return
    end
    local rank = order[mkey] or 99
    if not best or cost < bestCost or (cost == bestCost and rank < bestRank) then
      best, bestCost, bestRank = mkey, cost, rank
    end
  end
  consider(P.myKey, myCost, not P.isLeader or not leaderBusy(t), K.target and K.target.key)
  for _, m in ipairs(P.members) do
    local p = P.peers[m.key]
    if m.key ~= P.myKey and p and p.s and P.peerOnline(m.key) and type(p.s.pk) == "table" then
      consider(m.key, tonumber(p.s.pk[key]), m.key ~= P.leaderKey or p.s.pki == true, p.s.pkc)
    end
  end
  return best
end

P.on("beforeWrite", function(st)
  local pk = {}
  for k, v in pairs(seen) do
    pk[k] = v.cost
  end
  st.pk = pk
  st.pkc = K.target and K.target.key or nil
  st.pki = P.isLeader and enabled() and cfg.leader and not leaderBusy(P.now()) or nil
end)

local function drop(status)
  K.target, K.busy, K.status = nil, false, status or ""
end

P.every("pickup", 250, function(t)
  local me = P.me()
  local my = me:getPosition()
  if not my or not enabled() then
    seen = {}
    return drop()
  end
  seen = scan(my)
  -- newly seen item: let the others' path info arrive via sync (2 rounds), then choose
  local fresh = {}
  for key in pairs(seen) do
    fresh[key] = firstSeen[key] or t
  end
  firstSeen = fresh
  local bestKey, best
  for key, v in pairs(seen) do
    if t - firstSeen[key] >= 350 and ownerOf(key, v.cost, t) == P.myKey and (not best or v.cost < best.cost) then
      bestKey, best = key, v
    end
  end
  if not best then
    return drop()
  end
  if not K.target or K.target.key ~= bestKey then
    K.target = { key = bestKey, pos = best.pos }
  end
  K.busy = not P.isLeader -- on followers the follow module pauses
  K.status = "Picking up Box/Orb"
  if P.isLeader and (me:isWalking() or me:isAutoWalking()) then
    return -- don't interrupt the leader's walk (our own path or the user's click)
  end
  if P.Follow and P.Follow.goTo then
    K.walkAt = t
    -- the Box/Orb tile is not "pathable": don't cut the last step (otherwise it stops next to it)
    P.Follow.goTo(t, best.pos, { precision = 0, allowUnsafeLast = true })
  end
end)
