-- Follow: formation (AUTO/STACK/LINE), CHAIN, SPREAD, STOP + floor/teleport transitions + doors
-- Single movement manager: ONE target per tick, repath only when the target changes / when stuck.
local P = Party
local cfg = P.cfg.follow
local F = { status = "-", formation = "stack", formationAt = 0 }
P.Follow = F

--------------------------------------------------------------------------
-- Trail, transition and unsafe tile records - everyone records
--------------------------------------------------------------------------
local TRAIL_MAX = 15
F.trails = {} -- trails[key] = {pos1(newest), pos2, ...}

local function pushTrail(key, pos)
  if not pos then
    return
  end
  local tr = F.trails[key]
  if not tr then
    tr = {}
    F.trails[key] = tr
  end
  if tr[1] and P.samePos(tr[1], pos) then
    return
  end
  table.insert(tr, 1, P.copyPos(pos))
  if #tr > TRAIL_MAX then
    table.remove(tr)
  end
end

P.store.unsafe = P.store.unsafe or {}
local unsafe = P.store.unsafe
local unsafeCount = 0
for _ in pairs(unsafe) do
  unsafeCount = unsafeCount + 1
end
function F.markUnsafe(pos)
  if not pos then
    return
  end
  local k = P.posKey(pos)
  if unsafe[k] then
    return
  end
  if unsafeCount > 600 then -- cap the size
    -- `next` is not in the sandbox (executor.lua:80-100): take the first key with pairs
    for kk in pairs(unsafe) do -- luacheck: ignore 512
      unsafe[kk] = nil
      break
    end
  else
    unsafeCount = unsafeCount + 1
  end
  unsafe[k] = true
end

-- for callers that already have the minimap color (roamer: no second minimap query for the same tile):
-- marked unsafe tile or stair color -> true. The tile (pathable) check is left to the caller.
function F.unsafeByColor(pos, color)
  if unsafe[P.posKey(pos)] then
    return true
  end
  return type(color) == "number" and color >= cfg.floorChangeMinimapColor and color <= cfg.floorChangeMinimapColor + 3
end

-- Accept a walkable field even when the client flags it as "not pathable".
-- Keep the non-walkable check and marked stairs/portals in both searches and final steps.
function F.options(opts)
  opts = opts or {}
  if cfg.crossFields ~= false then
    opts.ignoreNonPathable, opts.ignoreFields, opts.ignoreCost = true, true, true
  end
  opts.ignoreNonWalkable, opts.ignoreStairs = false, false
  return opts
end
function F.path(from, dest, steps, opts)
  return findPath(from, dest, steps, F.options(opts))
end
-- itemOk: skip the "not pathable" check (a Box/Orb tile is not pathable but can be stepped on)
function F.portalTile(pos)
  local tile=g_map.getTile(pos)
  if tile and tile.getItems then
    for _,it in ipairs(tile:getItems() or {}) do
      if it.getId and it:getId()==1949 then return true end
    end
  end
  return false
end
function F.isUnsafe(pos, itemOk)
  if F.portalTile(pos) then return true end
  if unsafe[P.posKey(pos)] then
    return true
  end
  -- stairs/hole/ramp: minimap 210-213 (same range as OTCv8 map.cpp findEveryPath)
  local ok, color = pcall(g_map.getMinimapColor, pos)
  if
    ok
    and type(color) == "number"
    and color >= cfg.floorChangeMinimapColor
    and color <= cfg.floorChangeMinimapColor + 3
  then
    return true
  end
  if itemOk then
    return false
  end
  -- portal/forcefield/field: no minimap color but not "pathable"
  local tile = g_map.getTile(pos)
  if not tile then return false end
  if not tile:isWalkable(true) then return true end
  return cfg.crossFields == false and not tile:isPathable()
end

local lastUse, lastUseWith
P.on("use", function(pos, itemId)
  if pos and pos.x ~= 65535 then
    lastUse = { pos = P.copyPos(pos), itemId = itemId, t = P.now() }
  end
end)
P.on("useWith", function(pos, itemId, target)
  local tp = target and target.getPosition and target:getPosition()
  if tp then
    lastUseWith = { pos = P.copyPos(tp), itemId = itemId, t = P.now() }
  end
end)

local trSeq = 0
local lastStep = nil -- last single-tile step: for portal detection
local activeTr = nil -- transition I am currently executing
F.done = {} -- ids of transitions I have executed

-- Persistent route graph: every transition I have seen (mine + other members'), in character storage (P.store.routes).
-- A follower that respawns in town after dying finds the way (town -> portal -> hunt) that is not in the
-- leader's last 20 transitions here.
P.store.routes = type(P.store.routes) == "table" and P.store.routes or {}
local routes = P.store.routes
local routeIdx = {}
local function posOk(p)
  return type(p) == "table" and type(p.x) == "number" and type(p.y) == "number" and type(p.z) == "number"
end
local function rkey(x)
  return string.format("%d,%d,%d>%d,%d,%d", x.from.x, x.from.y, x.from.z, x.to.x, x.to.y, x.to.z)
end
for _, r in ipairs(routes) do
  if type(r) == "table" and r.k then
    routeIdx[r.k] = r
  end
end
local function addRoute(x)
  if type(x) ~= "table" or not posOk(x.from) or not posOk(x.to) then
    return
  end
  local k = rkey(x)
  local r = routeIdx[k]
  if r then
    r.seen = os.time()
    return
  end
  r = {
    k = k,
    id = "r:" .. k,
    kind = x.kind,
    from = P.copyPos(x.from),
    to = P.copyPos(x.to),
    enter = posOk(x.enter) and P.copyPos(x.enter) or nil,
    use = type(x.use) == "table" and posOk(x.use.pos) and { pos = P.copyPos(x.use.pos), itemId = x.use.itemId } or nil,
    useWith = type(x.useWith) == "table" and posOk(x.useWith.pos) and {
      pos = P.copyPos(x.useWith.pos),
      itemId = x.useWith.itemId,
    } or nil,
    seen = os.time(),
  }
  table.insert(routes, r)
  routeIdx[k] = r
  if #routes > (cfg.routeMax or 300) then
    local oldest = 1
    for i, q in ipairs(routes) do
      if (q.seen or 0) < (routes[oldest].seen or 0) then
        oldest = i
      end
    end
    routeIdx[routes[oldest].k] = nil
    table.remove(routes, oldest)
  end
end
F.addRoute = addRoute
F.routes = routes
-- Known areas: r.next[q.k] = after arriving via r I walked to q (same area, no transition in between).
-- P.store.ent = the transition I last arrived through (my current area; published as state.ent, cleared on death).
-- The route plan trusts these; a walk leg it has never seen (straight line, ignores walls) costs routeUnknownCost
-- extra. In game: from the temple the follower took the town portal whose arrival was closest to the leader as the
-- crow flies (another spawn) once the leader's last 20 transitions no longer held the way in.
F.via = P.store.ent

-- Footprints (state.crumbs, newest first, every crumbGap tiles): a follower left far behind whose long path search
-- fails (unseen tiles / node limit) walks the leader's real path back to it.
P.state.crumbs = P.state.crumbs or {}
local function addCrumb(p)
  local cr = P.state.crumbs
  local c1 = cr[1]
  if c1 and c1.z == p.z and P.dist(c1, p) < (cfg.crumbGap or 3) then
    return
  end
  table.insert(cr, 1, { x = p.x, y = p.y, z = p.z })
  while #cr > (cfg.crumbMax or 40) do
    table.remove(cr)
  end
end

P.on("selfMove", function(newPos, oldPos)
  if newPos and F.fieldTarget and P.samePos(F.fieldTarget,newPos) and P.now()-F.fieldAt<1800 then
    F.crossed=(F.crossed or 0)+1
    F.fieldTarget=nil
  end
  pushTrail(P.myKey, newPos)
  if not newPos or not oldPos then
    return
  end
  addCrumb(newPos)
  if newPos.z == oldPos.z and P.dist(newPos, oldPos) <= 1 then
    -- portal tile is not pathable: record it the moment it is stepped on (after teleport it may leave the map)
    local tile = g_map.getTile(newPos)
    lastStep =
      { from = P.copyPos(oldPos), to = P.copyPos(newPos), at = P.now(), portal = tile ~= nil and not tile:isPathable() }
    return
  end
  -- floor change / teleport (death -> temple teleport is not a transition)
  if P.Revive and P.Revive.armed then
    F.via, P.store.ent = nil, nil
    P.state.crumbs = {}
    return
  end
  if F.escapePending and P.now() - F.escapePending < 1500 then
    F.escape = { at = P.now(), to = P.copyPos(newPos) }
  end
  F.escapePending = nil
  local t = P.now()
  -- if the same event arrives twice (client re-notification) skip the second record
  local last = P.state.tr[1]
  if last and P.samePos(last.from, oldPos) and P.samePos(last.to, newPos) and t - (last.at or 0) < 1500 then
    return
  end
  trSeq = trSeq + 1
  local x = { id = os.time() * 100 + (trSeq % 100), at = t, from = P.copyPos(oldPos), to = P.copyPos(newPos) }
  if lastUse and t - lastUse.t < 2500 and P.dist(lastUse.pos, oldPos) <= 1 and lastUse.pos.z == oldPos.z then
    x.use = { pos = lastUse.pos, itemId = lastUse.itemId }
    x.kind = "use"
  elseif lastUseWith and t - lastUseWith.t < 2500 and P.dist(lastUseWith.pos, oldPos) <= 1 then
    x.useWith = { pos = lastUseWith.pos, itemId = lastUseWith.itemId }
    x.kind = "item"
  elseif lastStep and lastStep.portal and P.samePos(lastStep.to, oldPos) and t - lastStep.at < 1500 then
    -- portal: first a step onto the portal tile (from->P), then the teleport (P->to). Transition = step from the previous tile to P
    x.from, x.enter, x.kind = lastStep.from, P.copyPos(oldPos), "portal"
    F.markUnsafe(x.enter)
  else
    -- stairs: the server moves us straight to the target floor; entered tile = from + last direction
    x.kind = "floor/teleport"
    local d = g_game.getLastWalkDir()
    if d and P.DIRS[d] then
      x.enter = P.offset(oldPos, d)
      F.markUnsafe(x.enter)
    end
  end
  lastStep = nil
  lastUse, lastUseWith = nil, nil
  table.insert(P.state.tr, 1, x)
  addRoute(x)
  local k = rkey(x)
  local prev = F.via and routeIdx[F.via]
  if prev and prev.k ~= k then
    prev.next = type(prev.next) == "table" and prev.next or {}
    prev.next[k] = true
  end
  F.via, P.store.ent = k, k
  while #P.state.tr > 20 do -- so a follower returning from the temple after death can follow a long transition chain
    table.remove(P.state.tr)
  end
  if activeTr then
    F.done[activeTr.id] = true
    activeTr = nil
  end
  F.plan = nil -- replan from the new position
  -- new area: walking to the leader may work from here (it was "no progress" only in the old area)
  F.directBadUntil, F.farBest = nil, nil
end)

P.on("creatureMove", function(c, newPos)
  if not c or not c:isPlayer() or not newPos then
    return
  end
  local key = P.key(c:getName())
  if P.byKey[key] and key ~= P.myKey then
    pushTrail(key, newPos)
  end
end)

-- Learn other members' transition entries (to avoid them in our own paths)
P.on("peerState", function(_, s)
  if type(s.tr) ~= "table" then
    return
  end
  for _, x in ipairs(s.tr) do
    if type(x) == "table" then
      if x.enter then
        F.markUnsafe(x.enter)
      end
      addRoute(x)
    end
  end
end)

P.on("beforeWrite", function(st)
  local tr = F.trails[P.myKey]
  st.trail = tr and { tr[1], tr[2], tr[3], tr[4], tr[5], tr[6], tr[7], tr[8] } or nil
  st.fs = F.status
  st.ent = P.store.ent
end)

--------------------------------------------------------------------------
-- Tile checks
--------------------------------------------------------------------------
local function memberCreature(c)
  return c:isPlayer() and P.byKey[P.key(c:getName())] ~= nil
end

-- walkable + not a transition tile + no non-party creature
local function freeTile(pos)
  local tile = g_map.getTile(pos)
  if not tile or not tile:isWalkable(true) then
    return false
  end
  if F.isUnsafe(pos) then
    return false
  end
  for _, c in ipairs(tile:getCreatures()) do
    if not memberCreature(c) then
      return false
    end
  end
  return true
end

local function inFrontCone(apos, adir, pos)
  local v = P.DIRS[adir]
  if not v then
    return false
  end
  local dx, dy = pos.x - apos.x, pos.y - apos.y
  return P.dist(apos, pos) <= cfg.frontGuard and (dx * v.x + dy * v.y) > 0
end

-- lane in front of the leader (corridor): forward 1..frontGuard+3, side <= 1
local function inLane(apos, adir, pos)
  local v = P.DIRS[adir]
  if not v then
    return false
  end
  local dx, dy = pos.x - apos.x, pos.y - apos.y
  local fwd = dx * v.x + dy * v.y
  return fwd > 0 and fwd <= cfg.frontGuard + 3 and math.abs(dx * v.y - dy * v.x) <= 1
end

-- free tile away from the leader (ahead): straight, then diagonal-forward (chained retreat in a corridor)
local function aheadTile(my, adir)
  local v = P.DIRS[adir]
  if not v then
    return nil
  end
  local cands = { { x = my.x + v.x, y = my.y + v.y, z = my.z } }
  if v.x == 0 or v.y == 0 then
    table.insert(cands, { x = my.x + v.x + v.y, y = my.y + v.y + v.x, z = my.z })
    table.insert(cands, { x = my.x + v.x - v.y, y = my.y + v.y - v.x, z = my.z })
  end
  for _, p in ipairs(cands) do
    local tile = g_map.getTile(p)
    if tile and tile:isWalkable(false) and not F.isUnsafe(p) then
      return p
    end
  end
  return nil
end

-- step sideways out of the lane (open area); nil if none
local function laneSide(apos, adir, my)
  local best, bestD
  for d = 0, 7 do
    local p = P.offset(my, d)
    local tile = g_map.getTile(p)
    if
      tile
      and tile:isWalkable(false)
      and not F.isUnsafe(p)
      and not inLane(apos, adir, p)
      and not inFrontCone(apos, adir, p)
      and not P.samePos(p, apos)
    then
      local dd = P.dist(p, apos)
      if not bestD or dd < bestD then
        best, bestD = p, dd
      end
    end
  end
  return best
end

-- there is a party member behind me (leader side) with no room to dodge sideways (corridor):
-- it needs my tile to get out of the way
local function blockedBehind(apos, adir, my)
  local v = P.DIRS[adir]
  local bp = v and { x = my.x - v.x, y = my.y - v.y, z = my.z }
  local tile = bp and g_map.getTile(bp)
  if not tile then
    return false
  end
  local member = false
  for _, c in ipairs(tile:getCreatures()) do
    if memberCreature(c) then
      member = true
    end
  end
  if not member then
    return false
  end
  for d = 0, 7 do
    local p = P.offset(bp, d)
    local t = g_map.getTile(p)
    if
      t
      and t:isWalkable(false)
      and not inFrontCone(apos, adir, p)
      and not inLane(apos, adir, p)
      and not P.samePos(p, apos)
    then
      return false -- it can dodge sideways, no need to wait for me
    end
  end
  return true
end

--------------------------------------------------------------------------
-- Leader intent: broadcasts the direction when a walk key is pressed (a diagonal key does not turn,
-- otherwise followers cannot know the leader wants to go back/diagonally)
-- Keys: game_walking/walking.lua:48-118 (arrows, Numpad, WASD+QEZC when chat is off)
--------------------------------------------------------------------------
local WALK_KEYS = {
  Up = 0,
  Right = 1,
  Down = 2,
  Left = 3,
  Numpad8 = 0,
  Numpad6 = 1,
  Numpad2 = 2,
  Numpad4 = 3,
  Numpad9 = 4,
  Numpad3 = 5,
  Numpad1 = 6,
  Numpad7 = 7,
}
local WASD_KEYS = { W = 0, D = 1, S = 2, A = 3, E = 4, C = 5, Z = 6, Q = 7 }
local function chatOn()
  local ok, v = pcall(function()
    return modules.game_console.isChatEnabled()
  end)
  return not ok or v ~= false
end

if P.isLeader then
  local n, lastAt = 0, -1000
  local function onWalkKey(keys)
    local d = WALK_KEYS[keys]
    if d == nil and not chatOn() then
      d = WASD_KEYS[keys]
    end
    if d == nil then
      return
    end
    local t = P.now()
    F.lastKeyAt = t -- 75_pickup: is the leader walking manually
    local cur = P.state.intent
    if cur and cur.d == d and t - lastAt < 150 then
      return
    end
    n, lastAt = n + 1, t
    P.state.intent = { d = d, n = n }
  end
  -- bot walking (roamer / Box-Orb / return): no key, but followers should give way the same way
  function F.setIntent(d)
    if not P.DIRS[d] then
      return
    end
    local t = P.now()
    local cur = P.state.intent
    if cur and cur.d == d and t - lastAt < 150 then
      return
    end
    n, lastAt = n + 1, t
    P.state.intent = { d = d, n = n }
  end
  local function safe(keys)
    local ok, err = pcall(onWalkKey, keys)
    if not ok then
      P.warn("key error: " .. tostring(err), "intent")
    end
  end
  onKeyDown(safe)
  onKeyPress(safe)
end

-- follower: the leader's fresh intent direction if any, otherwise the direction it faces
local seen = { n = nil, at = -100000, d = nil }
local function frontDir(akey, a)
  if akey == P.leaderKey then
    local p = P.peers[P.leaderKey]
    local it = p and p.s and p.s.intent
    if type(it) == "table" and it.n ~= nil and P.DIRS[it.d] then
      if it.n ~= seen.n then
        seen.n, seen.at, seen.d = it.n, P.now(), it.d
      end
      if P.now() - seen.at < cfg.intentMs then
        return seen.d, true
      end
    end
  end
  return a.dir, false
end
F.frontDir = frontDir

-- if I am in front of the leader: the free neighbour tile outside the front cone closest to the leader
local function dodgeTile(apos, adir, my)
  local best, bestD
  for d = 0, 7 do
    local p = P.offset(my, d)
    if freeTile(p) and not inFrontCone(apos, adir, p) and not P.samePos(p, apos) then
      local dd = P.dist(p, apos)
      if not bestD or dd < bestD then
        best, bestD = p, dd
      end
    end
  end
  return best
end

-- dead-end corridor: nowhere to dodge ahead, the tile in front is a stair (floor change, not portal) -> step on it.
-- Followers must not line up in front of the stairs and block the leader turning back to descend (seen in game).
local function isStair(p)
  if F.portalTile(p) then return false end
  local ok, color = pcall(g_map.getMinimapColor, p)
  if
    ok
    and type(color) == "number"
    and color >= cfg.floorChangeMinimapColor
    and color <= cfg.floorChangeMinimapColor + 3
  then
    return true
  end
  for _, r in ipairs(F.routes or {}) do
    if r.enter and r.kind ~= "portal" and P.samePos(r.enter, p) then
      return true
    end
  end
  return false
end
local function stairAhead(my, adir)
  local v = P.DIRS[adir]
  if not v then
    return nil
  end
  local cands = { { x = my.x + v.x, y = my.y + v.y, z = my.z } }
  if v.x == 0 or v.y == 0 then
    table.insert(cands, { x = my.x + v.x + v.y, y = my.y + v.y + v.x, z = my.z })
    table.insert(cands, { x = my.x + v.x - v.y, y = my.y + v.y - v.x, z = my.z })
  end
  for _, p in ipairs(cands) do
    local tile = g_map.getTile(p)
    if tile and tile:isWalkable(false) and isStair(p) then
      return p
    end
  end
  return nil
end

--------------------------------------------------------------------------
-- Movement manager
--------------------------------------------------------------------------
local M = { dest = nil, issuedAt = 0, progPos = nil, progAt = 0, doorAt = 0, longDest = nil, longAt = -1e9 }
F.move = M
-- Keep multi-step paths intact between walking animations. Drop stale paths on a
-- deviation or when the client stops making progress.
P.on("selfMove",function(p)
  if not M.line then return end
  if p and P.samePos(p,M.line[1]) then
    table.remove(M.line,1)
    M.progress=now
    if #M.line==0 then M.line=nil end
  elseif not p or not P.samePos(p,M.lastPoint) then M.line=nil end
  M.lastPoint=p and P.copyPos(p)
end)

local function stopWalking()
  local me = P.me()
  if me:isAutoWalking() or me:isWalking() then
    me:stopAutoWalk()
    g_game.stop()
  end
  M.dest,M.line = nil,nil
end
F.stop = stopWalking

-- cut the path before an unsafe tile (except the target)
local function cutUnsafe(from, path, allowLast)
  local p = from
  for i, d in ipairs(path) do
    p = P.offset(p, d)
    local last = (i == #path)
    if F.portalTile(p) or (F.isUnsafe(p) and not (last and allowLast)) then
      local cut = {}
      for j = 1, i - 1 do
        cut[j] = path[j]
      end
      return cut
    end
  end
  return path
end

-- open a closed door: neighbour toward the target, unwalkable, with a usable item
local function tryDoor(t, my, dest)
  if t - M.doorAt < cfg.doorRetry then
    return false
  end
  local d = P.dirTo(my, dest)
  if not d then
    return false
  end
  local ring = { 0, 4, 1, 5, 2, 6, 3, 7 } -- compass order
  local idx = 1
  for i, v in ipairs(ring) do
    if v == d then
      idx = i
    end
  end
  for _, off in ipairs({ 0, 1, -1 }) do
    local dd = ring[((idx - 1 + off) % 8) + 1]
    local p = P.offset(my, dd)
    local tile = g_map.getTile(p)
    if tile and not tile:isWalkable(true) and not tile:hasCreature() then
      local thing = tile:getTopUseThing()
      if thing and thing:isItem() and thing:isNotMoveable() then
        M.doorAt = t
        g_game.use(thing)
        return true
      end
    end
  end
  return false
end

-- are the creatures on the path only party members (with monsters/strangers going around is right)
local function memberOnly(from, path)
  local p = from
  for i = 1, math.min(#path, 12) do
    p = P.offset(p, path[i])
    local tile = g_map.getTile(p)
    if tile then
      for _, c in ipairs(tile:getCreatures()) do
        if not memberCreature(c) then
          return false
        end
      end
    end
  end
  return true
end

-- opts: precision (0), allowUnsafeLast (bool)
function F.goTo(t, dest, opts)
  opts = opts or {}
  local me = P.me()
  local my = me:getPosition()
  if not my or not dest or dest.z ~= my.z then
    return false
  end
  local prec = opts.precision or 0
  if P.dist(my, dest) <= prec and (prec > 0 or P.samePos(my, dest)) then
    M.dest,M.line = nil,nil
    return true
  end

  if not P.samePos(my, M.progPos) then
    M.progPos, M.progAt = P.copyPos(my), t
  end
  local stuck = t - M.progAt > cfg.stuckMs
  local walking = me:isWalking() or me:isAutoWalking()

  -- already heading to the same target: leave it
  if walking and M.dest and P.dist(M.dest, dest) < cfg.repathMove and not stuck then
    return false
  end
  local fast=P.AI.cruise()
  -- A second autoWalk uses a path relative to the *new* starting position.
  -- Never queue overlapping directions next to portal rows.
  if isInPz() and (walking or (M.line and t-M.progress<650)) and not stuck then return false end
  if fast and M.line and M.dest and P.dist(M.dest,dest)<cfg.repathMove and t-M.progress<380 and not stuck then return false end
  if fast and M.dest and P.samePos(M.dest,dest) and P.samePos(M.issuedFrom,my) and t-M.issuedAt<260 then
    return false
  end
  if t - M.issuedAt < (fast and 100 or 150) then
    return false
  end

  M.line=nil
  -- neighbour tile: single step (instant reaction)
  if P.dist(my, dest) == 1 and prec == 0 then
    if not walking then
      local tile = g_map.getTile(dest)
      if tile and tile:isWalkable(false) and not F.portalTile(dest) and (opts.allowUnsafeLast or not F.isUnsafe(dest)) then
        M.issuedFrom=P.copyPos(my)
        M.issuedAt, M.dest = t, P.copyPos(dest)
        if F.setIntent then
          F.setIntent(P.dirTo(my, dest))
        end
        walk(P.dirTo(my, dest))
        return false
      end
    end
  end

  -- Cross walkable field tiles. cutUnsafe still rejects known transitions.
  local maxPath = opts.maxPath or cfg.maxPath -- roamer far target: its own limit
  local path = F.path(my, dest, maxPath, { precision = prec })
  -- leader (bot walking): if only followers block the way, direct path + intent instead of a long detour (they move aside)
  if F.setIntent and (not path or #path > 4) then
    local direct = F.path(my, dest, maxPath, { ignoreCreatures = true, precision = prec })
    if direct and (not path or #path > #direct + 4) and memberOnly(my, direct) then
      path = direct
    end
  end
  if not path then
    path = F.path(my, dest, maxPath, { ignoreCreatures = true, precision = math.max(prec, 1) })
  end
  if not path then
    if tryDoor(t, my, dest) then
      return false
    end
    -- far target (leader lost / return after death): the client's long path search
    -- (LocalPlayer:autoWalk: over the minimap, continues by itself in 127-step chunks)
    if not isInPz() and P.dist(my, dest) > 7 and opts.longWalk ~= false then
      local same = M.longDest and P.dist(M.longDest, dest) < 3
      if not same or (not walking and t - M.longAt > 2000) then
        M.longDest, M.longAt, M.issuedAt = P.copyPos(dest), t, t
        pcall(me.autoWalk, me, dest)
      end
      return false
    end
    if stuck then
      M.progAt = t
    end
    return false
  end
  path = cutUnsafe(my, path, opts.allowUnsafeLast)
  if #path == 0 and cfg.crossFields ~= false then
    -- An unknown short path might lead over a known portal. Try the ordinary detour once.
    local other=findPath(my,dest,maxPath,{precision=prec,ignoreStairs=false})
    if other then path=cutUnsafe(my,other,opts.allowUnsafeLast) end
  end
  if #path == 0 then
    return false
  end
  -- game.cpp Game::autoWalk: on 8.6 (no GameNewWalking) a path longer than 127 steps is rejected ("Auto walk path
  -- too great") and the character does not walk at all. Walk the first chunk; then repath (same target).
  local maxSteps = opts.steps or cfg.maxWalkSteps or 5
  if #path > maxSteps then
    local cut = {}
    for i = 1, maxSteps do
      cut[i] = path[i]
    end
    path = cut
  end
  M.issuedFrom=P.copyPos(my)
  M.issuedAt, M.dest = t, P.copyPos(dest)
  if F.setIntent then
    F.setIntent(path[1])
  end
  local first = P.offset(my,path[1])
  local tile = g_map.getTile(first)
  if tile and not tile:isPathable() and cfg.crossFields~=false and tile:isWalkable(false)
      and not F.isUnsafe(first) and not walking then
    local retry=F.fieldTarget and P.samePos(first,F.fieldTarget) and t-F.fieldAt>=350
    F.fieldTarget=P.copyPos(first)
    F.fieldAt=t
    F.fieldSteps=(F.fieldSteps or 0)+1
    if not fast or #path<2 or retry then walk(path[1]);return false end
  end
  if (fast or isInPz()) and #path>=2 then
    M.line,M.lastPoint,M.progress={},P.copyPos(my),t
    local cursor=my
    for i,dir in ipairs(path) do cursor=P.offset(cursor,dir);M.line[i]=cursor end
  end
  g_game.autoWalk(path, my)
  return false
end

--------------------------------------------------------------------------
-- Target tile calculation
--------------------------------------------------------------------------
-- Online followers on the same floor (config order)
local function activeFollowers(z)
  local list = {}
  for _, m in ipairs(P.followers) do
    local inf = P.memberInfo(m.key)
    if inf and inf.pos.z == z then
      table.insert(list, { key = m.key, pos = inf.pos })
    end
  end
  return list
end

-- Leader's rear/side tiles (front cone excluded), rank: 0 straight behind, 1 rear diagonal, 2 side
local function rearSlots(apos, adir)
  local v = P.DIRS[adir] or P.DIRS[2]
  local slots = {}
  for d = 0, 7 do
    local p = P.offset(apos, d)
    local dot = P.DIRS[d].x * v.x + P.DIRS[d].y * v.y
    if dot <= 0 and freeTile(p) then
      local rank = 2
      if P.DIRS[d].x == -v.x and P.DIRS[d].y == -v.y then
        rank = 0
      elseif dot < 0 then
        rank = 1
      end
      table.insert(slots, { pos = p, rank = rank })
    end
  end
  return slots
end

-- Deterministic assignment: every client gets the same result
local function assignSlot(slots, followers, my)
  local taken = {}
  for _, f in ipairs(followers) do
    local fpos = (f.key == P.myKey) and my or f.pos
    local best, bestCost
    for i, s in ipairs(slots) do
      if not taken[i] then
        local cost = s.rank * 2 + P.dist(fpos, s.pos)
        if P.samePos(fpos, s.pos) then
          cost = cost - 3
        end
        if not bestCost or cost < bestCost then
          best, bestCost = i, cost
        end
      end
    end
    if not best then
      return nil
    end
    taken[best] = true
    if f.key == P.myKey then
      return slots[best].pos
    end
  end
  return nil
end

local function trailOf(key, a)
  local tr = F.trails[key]
  if (not tr or #tr < 2) and not a.visible then
    local p = P.peers[key]
    if p and p.s and type(p.s.trail) == "table" then
      tr = p.s.trail
    end
  end
  return tr or {}
end

-- LINE: k-th tile on the leader's trail
local function lineSlot(akey, a, idx)
  local tr = trailOf(akey, a)
  local n = 0
  local prev = a.pos
  for _, p in ipairs(tr) do
    -- trail break (portal/floor): what came before is on the other side, do not go back there
    if p.z ~= prev.z or P.dist(p, prev) > 2 then
      return nil
    end
    prev = p
    if not P.samePos(p, a.pos) then
      n = n + 1
      if n == idx then
        return p
      end
    end
  end
  return nil
end

local spreadDirs = { 6, 5, 7, 4, 3, 1, 2, 0 }
local function spreadSlot(a, idx)
  local d = spreadDirs[((idx - 1) % #spreadDirs) + 1]
  local target = P.offset(a.pos, d, cfg.spreadDistance)
  if freeTile(target) then
    return target
  end
  for r = 1, 2 do
    for dx = -r, r do
      for dy = -r, r do
        local p = { x = target.x + dx, y = target.y + dy, z = target.z }
        if freeTile(p) then
          return p
        end
      end
    end
  end
  return nil
end

local function chainAnchor()
  -- leader, then followers in config order: I follow the online one right before me
  local prev = P.leaderKey
  for _, m in ipairs(P.followers) do
    if m.key == P.myKey then
      return prev
    end
    if P.memberInfo(m.key) then
      prev = m.key
    end
  end
  return P.leaderKey
end

--------------------------------------------------------------------------
-- Transition (floor / teleport) following
--------------------------------------------------------------------------
local function transitionsOf(key)
  local p = P.peers[key]
  return (p and p.s and type(p.s.tr) == "table") and p.s.tr or {}
end

local function score(pos, apos)
  return P.dist(pos, apos) + (pos.z == apos.z and 0 or 100)
end

local function pickTransition(akey, my, apos)
  local best
  for _, x in ipairs(transitionsOf(akey)) do
    if
      type(x) == "table"
      and x.id
      and x.from
      and x.to
      and not F.done[x.id]
      and x.from.z == my.z
      and score(x.to, apos) < score(my, apos)
      and (not best or x.id > best.id)
    then
      best = x
    end
  end
  return best
end

-- Route plan (Dijkstra, transitions are nodes): shortest "walk + transition + walk ..." chain from me to the
-- leader; returns the first transition. Walk cost is tile distance (ignores walls); if direct walking makes no
-- progress (same floor but separate area: town / hunting ground) the direct path is invalid for a while.
-- An unreachable transition is excluded for 5 min.
local function planRoute(t, my, apos, ent)
  local walkMax = cfg.routeWalkMax or 250
  local unknown = cfg.routeUnknownCost or 200
  local bestCost, best = math.huge, nil
  if my.z == apos.z and (F.directBadUntil or 0) < t then
    bestCost = P.dist(my, apos)
  end
  local cost, first, done = {}, {}, {}
  for i, r in ipairs(routes) do
    if r.from.z == my.z and (r.badUntil or 0) < t then
      local d = P.dist(my, r.from)
      if d <= walkMax then
        cost[i], first[i] = d + 1, r
      end
    end
  end
  while true do
    local i, c = nil, math.huge
    for j, cj in pairs(cost) do
      if not done[j] and cj < c then
        i, c = j, cj
      end
    end
    if not i or c >= bestCost then
      break
    end
    done[i] = true
    local r = routes[i]
    -- last leg: known only if this is the transition the leader itself arrived through
    local last = P.dist(r.to, apos) + ((ent and r.k ~= ent) and unknown or 0)
    if r.to.z == apos.z and c + last < bestCost then
      bestCost, best = c + last, first[i]
    end
    for j, q in ipairs(routes) do
      if not done[j] and q.from.z == r.to.z and (q.badUntil or 0) < t then
        local d = P.dist(r.to, q.from)
        local w = d + ((type(r.next) == "table" and r.next[q.k]) and 0 or unknown)
        if d <= walkMax and c + w + 1 < (cost[j] or math.huge) then
          cost[j], first[j] = c + w + 1, first[i]
        end
      end
    end
  end
  return best
end
F.planRoute = planRoute

local trArriveAt = 0
local function runTransition(t, my, x)
  if not activeTr or activeTr.id ~= x.id then
    activeTr = x
    trArriveAt = 0
    F.trStartAt = t
  end
  local target = x.from
  if x.use then
    target = x.use.pos
  end
  if x.useWith then
    target = x.useWith.pos
  end

  local near = (x.enter and P.samePos(my, x.from)) or (not x.enter and P.dist(my, target) <= 1 and my.z == target.z)
  if not near then
    trArriveAt = 0
    F.status = string.format("going to transition (%s %d,%d)", tostring(x.kind or "?"), target.x, target.y)
    if x.enter then
      -- if from is the portal itself (old record / portal not pathable) allow stepping on it
      return F.goTo(t, x.from, { allowUnsafeLast = true })
    end
    return F.goTo(t, target, { precision = 1 })
  end

  if trArriveAt == 0 then
    trArriveAt = t
  end
  if t - trArriveAt < cfg.transitionStagger * math.max(0, P.followerIndex - 1) then
    F.status = "waiting for transition turn"
    return
  end
  if t - (F.trAt or 0) < cfg.transitionRetry then
    return
  end
  F.trAt = t
  F.status = "transition: " .. tostring(x.kind or "?")
  if x.enter then
    walk(P.dirTo(my, x.enter))
  elseif x.use then
    local tile = g_map.getTile(x.use.pos)
    local thing = tile and tile:getTopUseThing()
    if thing then
      g_game.use(thing)
    end
  elseif x.useWith then
    local item = findItem(x.useWith.itemId)
    local tile = g_map.getTile(x.useWith.pos)
    local thing = tile and (tile:getTopUseThing() or tile:getGround())
    if item and thing then
      g_game.useWith(item, thing)
    end
  end
end

F.runTransition = runTransition

-- newest footprint of the leader near me (on screen: real tile info) that I can walk to; nil if the newest one is
-- where I stand (footprints continue elsewhere, e.g. through a portal -> transition logic)
local function pickCrumb(t, akey, my)
  if F.crumb and t - F.crumb.at < 500 and P.dist(my, F.crumb.pos) > 1 then
    return F.crumb.pos
  end
  F.crumb = nil
  local ps = P.peers[akey]
  local cr = ps and ps.s and ps.s.crumbs
  if type(cr) ~= "table" then
    return nil
  end
  local range = cfg.crumbRange or 7
  for _, c in ipairs(cr) do
    if posOk(c) and c.z == my.z and P.dist(my, c) <= range then
      if P.dist(my, c) <= 1 then
        return nil
      end
      if F.path(my, c, cfg.maxPath, { ignoreCreatures = true, precision = 1 }) then
        F.crumb = { at = t, pos = { x = c.x, y = c.y, z = c.z } }
        return F.crumb.pos
      end
    end
  end
  return nil
end

--------------------------------------------------------------------------
-- Main follow tick
--------------------------------------------------------------------------
local lostAt = 0
local stoppedOnce = false

P.every("follow", cfg.interval, function(t)
  if not P.isMember or P.isLeader then
    return
  end
  local ctl = P.ctl()
  local me = P.me()
  local my = me:getPosition()
  if not my then
    return
  end

  if ctl.mode == "stop" then
    if not stoppedOnce then
      stopWalking()
      stoppedOnce = true
    end
    F.status = "STOP"
    return
  end
  stoppedOnce = false

  -- talking to an NPC (70_npc) / picking up Box-Orb (75_pickup): that module drives movement
  if P.Npc and P.Npc.busy then
    F.status = P.Npc.status
    return
  end
  if P.Pickup and P.Pickup.busy then
    F.status = P.Pickup.status
    return
  end
  if P.Talent and P.Talent.busy then
    F.status = P.Talent.status
    return
  end

  local akey = (ctl.mode == "chain") and chainAnchor() or P.leaderKey
  local a = P.memberInfo(akey)
  if not a then
    if lostAt == 0 then
      lostAt = t
    end
    F.status = "leader lost"
    if t - lostAt > cfg.lostHoldMs then
      stopWalking()
    end
    return
  end
  lostAt = 0

  -- I gave way via the stairs: the leader comes too; do not go straight back and block it again
  if F.escape and a.pos.z ~= my.z and t - F.escape.at < (cfg.escapeHoldMs or 6000) then
    F.status = "gave way via stairs, waiting for leader"
    if P.samePos(my, F.escape.to) then
      local off = dodgeTile(my, nil, my)
      if off then
        F.goTo(t, off, { precision = 0 })
      end
    end
    return
  end
  -- other floor / far off screen / same floor but no path (portal behind a wall) -> use the leader's transition
  local x = pickTransition(akey, my, a.pos)
  local far = a.pos.z ~= my.z or P.dist(a.pos, my) > 8 or (not a.visible and P.dist(a.pos, my) > 7)
  -- diagnostics: separated from the leader for long -> one console line (send it when reporting "lost")
  if far then
    F.farSince = F.farSince or t
    if t - F.farSince > (cfg.lostLogMs or 30000) then
      P.log(
        string.format(
          "Follow: separated %ds | %s | me %d,%d,%d leader %d,%d,%d | transitions %d",
          math.floor((t - F.farSince) / 1000),
          tostring(F.status),
          my.x,
          my.y,
          my.z,
          a.pos.x,
          a.pos.y,
          a.pos.z,
          #transitionsOf(akey)
        ),
        "follow:lost",
        15000
      )
    end
  else
    F.farSince = nil
  end
  -- far away and not getting closer to the leader (separate area): drop the direct path for a while -> saved route
  local ad = P.dist(a.pos, my) + (a.pos.z ~= my.z and 100 or 0)
  if not far or not F.farBest or ad < F.farBest - 2 then
    F.farBest, F.farAt = ad, t
  elseif t - F.farAt > (cfg.directStuckMs or 15000) then
    F.directBadUntil, F.farBest, F.farAt = t + 120000, ad, t
  end
  -- same floor and the leader is merely far: WALK. The saved route (ignores walls) could pick another nearby spawn portal.
  -- Route plan: other floor, or direct walking made no progress for 15 s (separate area).
  local sameZ = a.pos.z == my.z
  local directBad = (F.directBadUntil or 0) >= t
  if x and sameZ and not directBad and P.dist(my, x.from) >= P.dist(my, a.pos) then
    x = nil -- leader's transition is farther than walking to the leader: walk first
  end
  -- left behind on the same floor and not getting closer (long path search fails): the leader's footprints
  if not x and far and sameZ and (t - (F.farAt or t) > (cfg.crumbAfterMs or 4000) or (F.crumbUntil or 0) >= t) then
    local c = pickCrumb(t, akey, my)
    if c then
      F.crumbUntil = t + 10000
      F.status = "following the leader's footprints"
      F.goTo(t, c, { precision = 1, longWalk = false })
      return
    end
  end
  if far and (not sameZ or directBad) then
    if not F.plan or t - F.plan.at > 2000 then
      local ps = P.peers[akey]
      local ent = ps and ps.s and type(ps.s.ent) == "string" and ps.s.ent or nil
      F.plan = { at = t, x = planRoute(t, my, a.pos, ent) }
    end
    local px = F.plan.x
    if px and (not x or (not x.enter and px.id ~= x.id)) then
      x = px
    end
    -- cannot reach the transition (no path): exclude it for 5 min
    if x and activeTr and activeTr.id == x.id and t - (F.trStartAt or t) > (cfg.routeTryMs or 60000) then
      local r = routeIdx[x.k or ""]
      if r then
        r.badUntil = t + 300000
      end
      F.plan, activeTr = nil, nil
    end
  end
  if far and isInPz() and P.AI.mode=="auto" then
    local lead=P.AI.data(P.leaderKey)
    local home=lead and lead.hallWay
    if home and home.run==P.AI.run and home.enter and P.AI.distance(my,home.enter)<18 and
       P.AI.distance(a.pos,home.to)<40 and F.portalTile(home.enter) then
      x=home
    end
    if x and (x.useWith or x.use) then x=nil end
  end
  if x and not far and not (activeTr and activeTr.id == x.id) then
    -- walk if the walking path is not much longer than via the portal; otherwise do what the leader did (portal)
    local path = F.path(my, a.pos, cfg.maxPath, { ignoreCreatures = true, precision = 1 })
    local via = P.dist(my, x.from) + 1 + P.dist(x.to, a.pos)
    if path and #path <= via + 4 then
      x = nil
    end
  end
  if x then
    return runTransition(t, my, x)
  end
  if a.pos.z ~= my.z then
    F.status = "different floor, no transition (records " .. #transitionsOf(akey) .. ")"
    return
  end
  activeTr = nil

  -- An off-screen formation slot can be stale, blocked or still inside a PZ.
  -- Rejoin the moving leader directly or use a reachable point on its latest trail.
  local gap=P.dist(my,a.pos)
  if gap>=4 or (isInPz() and P.peers[akey] and not P.peers[akey].s.pz and gap>1) then
    F.status="YETIS "..gap
    local quick=P.AI.cruise()
    if t-(F.joinAt or -1e9)<(quick and 100 or 230) and not P.samePos(my,a.pos) then return end
    F.joinAt=t
    if not F.joinPos or not P.samePos(F.joinPos,my) then
      F.joinPos,F.joinProgress=P.copyPos(my),t
    end
    local stalling=t-(F.joinProgress or t)>1200
    local target,precision=a.pos,1
    if stalling or gap>6 then
      local peer=P.peers[akey]
      local crumbs=peer and peer.s and peer.s.crumbs or {}
      local checked=0
      for _,p in ipairs(crumbs) do
        if p.z==my.z and P.dist(my,p)>1 and P.dist(my,p)<=7 and P.dist(p,a.pos)<gap and not F.isUnsafe(p) then
          checked=checked+1
          local path=F.path(my,p,18,{precision=1})
          if path and #path>0 then target=p;break end
          if checked>=4 then break end
        end
      end
    end
    if stalling and gap<=10 then
      local paths=findAllPaths(my,8,F.options({allowOnlyVisibleTiles=true}))
      local bd=gap
      for k,node in pairs(paths or {}) do
        local x,y,z=k:match("^(%d+),(%d+),(%d+)$")
        if x and node[3]>=0 then
          local p={x=tonumber(x),y=tonumber(y),z=tonumber(z)}
          local d=P.dist(p,a.pos)
          if d>0 and d<bd and not F.isUnsafe(p) then
            local tile=g_map.getTile(p)
            if tile and tile:isWalkable(false) then target,precision,bd=p,0,d end
          end
        end
      end
    end
    return F.goTo(t,target,{precision=precision,steps=quick and 6 or 4,longWalk=gap>10})
  end
  F.joinPos=nil
  local adir, intent = frontDir(akey, a)
  local dest, prec
  if ctl.mode == "spread" then
    dest = spreadSlot(a, P.followerIndex)
    F.status = "SPREAD"
  elseif ctl.mode == "chain" then
    local tr = trailOf(akey, a)
    dest = tr[2] and tr[2].z == my.z and P.dist(tr[2], a.pos) == 1 and tr[2] or nil
    if not dest then
      dest, prec = a.pos, 1
    end
    F.status = "CHAIN"
  else
    -- AUTO / STACK / LINE
    local followers = activeFollowers(a.pos.z)
    local slots = rearSlots(a.pos, adir)
    local want = ctl.mode
    if want == "auto" then
      want = (#slots >= #followers) and "stack" or "line"
      if want ~= F.formation and t - F.formationAt < cfg.autoHysteresis then
        want = F.formation
      end
    end
    if want ~= F.formation then
      F.formation, F.formationAt = want, t
    end
    if want == "stack" then
      dest = assignSlot(slots, followers, my)
    end
    if not dest then
      local idx = 1
      for i, f in ipairs(followers) do
        if f.key == P.myKey then
          idx = i
        end
      end
      dest = lineSlot(akey, a, idx)
    end
    if not dest then
      dest, prec = a.pos, 1
    end
    F.status = (ctl.mode == "auto" and "AUTO-" or "") .. want:upper()
  end

  -- the leader wants to walk toward me (a LINE/CHAIN target may also be in front of it): step aside
  -- (old V4.4.10 "yield": with no room sideways, chain-retreat ahead in a corridor; the member ahead moves too)
  -- In CHAIN the anchor is the member ahead of me: giving way always uses the leader's position and intent
  local ya, ydir, yint = a, adir, intent
  if akey ~= P.leaderKey then
    local la = P.memberInfo(P.leaderKey)
    if la and la.pos.z == my.z then
      ya = la
      ydir, yint = frontDir(P.leaderKey, la)
    else
      yint = false
    end
  end
  local unsafeOk = false
  if yint and ctl.mode ~= "spread" then
    local ap = ya.pos
    if
      inFrontCone(ap, ydir, my)
      and (
        not dest
        or P.samePos(dest, my)
        or inFrontCone(ap, ydir, dest)
        or inLane(ap, ydir, dest)
        or t - M.progAt > 300 -- cannot reach the target (corridor): move aside anyway
      )
    then
      local side = dodgeTile(ap, ydir, my) or aheadTile(my, ydir)
      if side then
        dest, prec = side, 0
        F.status = F.status .. " (give way)"
      end
    elseif inLane(ap, ydir, my) and blockedBehind(ap, ydir, my) then
      local ahead = laneSide(ap, ydir, my) or aheadTile(my, ydir)
      if ahead then
        dest, prec = ahead, 0
        F.status = F.status .. " (clear way)"
      end
    end
    -- dead-end corridor ends in stairs: no tile to dodge to -> take the stairs, wait there until the leader comes
    if
      (inFrontCone(ap, ydir, my) or inLane(ap, ydir, my))
      and not dodgeTile(ap, ydir, my)
      and not aheadTile(my, ydir)
    then
      local st = not isInPz() and stairAhead(my, ydir)
      if st then
        dest, prec, unsafeOk = st, 0, true
        F.escapePending = t
        F.status = F.status .. " (give way via stairs)"
      end
    end
  end

  -- never enter the front cone: if I am there go to the target at once (target is outside the cone)
  if dest and P.samePos(dest, my) and not inFrontCone(a.pos, adir, my) then
    M.dest,M.line = nil,nil
    return
  end
  if far then
    F.status = "leader far, no transition (records " .. #transitionsOf(akey) .. ")"
  end
  F.goTo(t, dest, { precision = prec or 0, allowUnsafeLast = unsafeOk })
end)
