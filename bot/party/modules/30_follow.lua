-- Takip: formasyon (AUTO/STACK/LINE), CHAIN, SPREAD, STOP + kat/teleport gecisi + kapi
-- Tek hareket yoneticisi: her turda TEK hedef, sadece hedef degisince / takilinca yeniden yol.
local P = Party
local cfg = P.cfg.follow
local F = { status = "-", formation = "stack", formationAt = 0 }
P.Follow = F

--------------------------------------------------------------------------
-- Iz (trail), gecis (transition), tehlikeli kare kaydi - herkes kaydeder
--------------------------------------------------------------------------
local TRAIL_MAX = 15
F.trails = {} -- trails[key] = {pos1(en yeni), pos2, ...}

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
  if unsafeCount > 600 then -- tasmasin
    -- `next` sandbox'ta yok (executor.lua:80-100): ilk anahtari pairs ile al
    for kk in pairs(unsafe) do -- luacheck: ignore 512
      unsafe[kk] = nil
      break
    end
  else
    unsafeCount = unsafeCount + 1
  end
  unsafe[k] = true
end

-- itemOk: "pathable degil" kontrolunu atla (Box/Orb karesi pathable degil ama ustune basilir)
function F.isUnsafe(pos, itemOk)
  if unsafe[P.posKey(pos)] then
    return true
  end
  -- merdiven/delik/rampa: minimap 210-213 (OTCv8 map.cpp findEveryPath ile ayni aralik)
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
  -- portal/forcefield/alan: minimapte renk yok ama "pathable" degil
  local tile = g_map.getTile(pos)
  return tile ~= nil and not tile:isPathable()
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
local lastStep = nil -- son tek kare adim: portal tespiti icin
local activeTr = nil -- su an uyguladigim gecis
F.done = {} -- uyguladigim gecis id'leri

P.on("selfMove", function(newPos, oldPos)
  pushTrail(P.myKey, newPos)
  if not newPos or not oldPos then
    return
  end
  if newPos.z == oldPos.z and P.dist(newPos, oldPos) <= 1 then
    -- portal karesi pathable degil: basildigi an kaydet (isinlaninca kare haritadan gidebilir)
    local tile = g_map.getTile(newPos)
    lastStep =
      { from = P.copyPos(oldPos), to = P.copyPos(newPos), at = P.now(), portal = tile ~= nil and not tile:isPathable() }
    return
  end
  -- kat degisimi / teleport
  local t = P.now()
  -- ayni olay iki kez gelirse (istemci tekrar bildirimi) ikinci kaydi atla
  local last = P.state.tr[1]
  if last and P.samePos(last.from, oldPos) and P.samePos(last.to, newPos) and t - (last.at or 0) < 1500 then
    return
  end
  trSeq = trSeq + 1
  local x = { id = os.time() * 100 + (trSeq % 100), at = t, from = P.copyPos(oldPos), to = P.copyPos(newPos) }
  if lastUse and t - lastUse.t < 2500 and P.dist(lastUse.pos, oldPos) <= 1 and lastUse.pos.z == oldPos.z then
    x.use = { pos = lastUse.pos, itemId = lastUse.itemId }
    x.kind = "kullan"
  elseif lastUseWith and t - lastUseWith.t < 2500 and P.dist(lastUseWith.pos, oldPos) <= 1 then
    x.useWith = { pos = lastUseWith.pos, itemId = lastUseWith.itemId }
    x.kind = "esya"
  elseif lastStep and lastStep.portal and P.samePos(lastStep.to, oldPos) and t - lastStep.at < 1500 then
    -- portal: once portal karesine adim (from->P), sonra isinlanma (P->to). Gecis = onceki kareden P'ye adim
    x.from, x.enter, x.kind = lastStep.from, P.copyPos(oldPos), "portal"
    F.markUnsafe(x.enter)
  else
    -- merdiven: sunucu dogrudan hedef kata tasir; girilen kare = from + son yon
    x.kind = "kat/isinlanma"
    local d = g_game.getLastWalkDir()
    if d and P.DIRS[d] then
      x.enter = P.offset(oldPos, d)
      F.markUnsafe(x.enter)
    end
  end
  lastStep = nil
  lastUse, lastUseWith = nil, nil
  table.insert(P.state.tr, 1, x)
  while #P.state.tr > 20 do -- olup tapinaktan donen takipci uzun gecis zincirini izleyebilsin
    table.remove(P.state.tr)
  end
  if activeTr then
    F.done[activeTr.id] = true
    activeTr = nil
  end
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

-- Diger uyelerin gecis girislerini ogren (kendi yollarimizda kacinmak icin)
P.on("peerState", function(_, s)
  if type(s.tr) ~= "table" then
    return
  end
  for _, x in ipairs(s.tr) do
    if type(x) == "table" and x.enter then
      F.markUnsafe(x.enter)
    end
  end
end)

P.on("beforeWrite", function(st)
  local tr = F.trails[P.myKey]
  st.trail = tr and { tr[1], tr[2], tr[3], tr[4], tr[5], tr[6], tr[7], tr[8] } or nil
  st.fs = F.status
end)

--------------------------------------------------------------------------
-- Kare kontrolleri
--------------------------------------------------------------------------
local function memberCreature(c)
  return c:isPlayer() and P.byKey[P.key(c:getName())] ~= nil
end

-- yurunebilir + gecis karesi degil + parti disi creature yok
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

-- liderin onundeki serit (koridor): ileri 1..frontGuard+3, yan <= 1
local function inLane(apos, adir, pos)
  local v = P.DIRS[adir]
  if not v then
    return false
  end
  local dx, dy = pos.x - apos.x, pos.y - apos.y
  local fwd = dx * v.x + dy * v.y
  return fwd > 0 and fwd <= cfg.frontGuard + 3 and math.abs(dx * v.y - dy * v.x) <= 1
end

-- liderden uzaga (one) bos kare: duz, sonra capraz-on (koridorda zincirleme geri cekilme)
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

-- seritten yana cik (acik alan); yoksa nil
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

-- arkamda (lider tarafinda) parti uyesi var ve yana kacacak yeri yok (koridor):
-- cekilmek icin benim kareme muhtac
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
      return false -- yana kacabilir, beni beklemesin
    end
  end
  return true
end

--------------------------------------------------------------------------
-- Liderin niyeti: yurume tusuna basinca yonu yayinlar (capraz tusla donulmez,
-- takipciler aksi halde liderin geri/capraz gitmek istedigini bilemez)
-- Tuslar: game_walking/walking.lua:48-118 (ok, Numpad, chat kapaliyken WASD+QEZC)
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
    F.lastKeyAt = t -- 75_pickup: lider elle yuruyor mu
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
      P.warn("tus hatasi: " .. tostring(err), "intent")
    end
  end
  onKeyDown(safe)
  onKeyPress(safe)
end

-- takipci: liderin taze niyeti varsa onun yonu, yoksa baktigi yon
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

-- liderin onundeysem: on koni disinda, lidere en yakin bos komsu kare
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

--------------------------------------------------------------------------
-- Hareket yoneticisi
--------------------------------------------------------------------------
local M = { dest = nil, issuedAt = 0, progPos = nil, progAt = 0, doorAt = 0, longDest = nil, longAt = -1e9 }
F.move = M

local function stopWalking()
  local me = P.me()
  if me:isAutoWalking() or me:isWalking() then
    me:stopAutoWalk()
    g_game.stop()
  end
  M.dest = nil
end
F.stop = stopWalking

-- yoldaki tehlikeli kareden (hedef haric) once kes
local function cutUnsafe(from, path, allowLast)
  local p = from
  for i, d in ipairs(path) do
    p = P.offset(p, d)
    local last = (i == #path)
    if F.isUnsafe(p) and not (last and allowLast) then
      local cut = {}
      for j = 1, i - 1 do
        cut[j] = path[j]
      end
      return cut
    end
  end
  return path
end

-- kapali kapiyi ac: hedef yonundeki komsu, yurunemeyen ve kullanilabilir esya
local function tryDoor(t, my, dest)
  if t - M.doorAt < cfg.doorRetry then
    return false
  end
  local d = P.dirTo(my, dest)
  if not d then
    return false
  end
  local ring = { 0, 4, 1, 5, 2, 6, 3, 7 } -- pusula sirasi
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
    M.dest = nil
    return true
  end

  if not P.samePos(my, M.progPos) then
    M.progPos, M.progAt = P.copyPos(my), t
  end
  local stuck = t - M.progAt > cfg.stuckMs
  local walking = me:isWalking() or me:isAutoWalking()

  -- ayni hedefe zaten gidiyorsak dokunma
  if walking and M.dest and P.dist(M.dest, dest) < cfg.repathMove and not stuck then
    return false
  end
  if t - M.issuedAt < 150 then
    return false
  end

  -- komsu kare: tek adim (anlik tepki)
  if P.dist(my, dest) == 1 and prec == 0 then
    if not walking then
      local tile = g_map.getTile(dest)
      if tile and tile:isWalkable(false) and (opts.allowUnsafeLast or not F.isUnsafe(dest)) then
        M.issuedAt, M.dest = t, P.copyPos(dest)
        walk(P.dirTo(my, dest))
        return false
      end
    end
  end

  -- ignoreNonPathable YOK: yol portal/alan uzerinden gecmesin (hedef karenin kendisi serbest)
  local maxPath = opts.maxPath or cfg.maxPath -- gezgin uzak hedef: kendi siniri
  local path = findPath(my, dest, maxPath, { precision = prec })
  if not path then
    path = findPath(my, dest, maxPath, { ignoreCreatures = true, precision = math.max(prec, 1) })
  end
  if not path then
    if tryDoor(t, my, dest) then
      return false
    end
    -- uzak hedef (lider kayboldu / oldukten sonra donus): istemcinin uzun yol aramasi
    -- (LocalPlayer:autoWalk: minimap uzerinden, 127 adimlik parcalarla kendisi devam eder)
    if P.dist(my, dest) > 7 and opts.longWalk ~= false then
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
  if #path == 0 then
    return false
  end
  M.issuedAt, M.dest = t, P.copyPos(dest)
  g_game.autoWalk(path, my)
  return false
end

--------------------------------------------------------------------------
-- Hedef kare hesabi
--------------------------------------------------------------------------
-- Cevrimici + ayni kattaki takipciler (config sirasi)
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

-- Liderin arka/yan kareleri (on koni haric), rank: 0 tam arka, 1 arka capraz, 2 yan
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

-- Deterministik dagitim: her client ayni sonucu bulur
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

-- LINE: liderin izinde k. kare
local function lineSlot(akey, a, idx)
  local tr = trailOf(akey, a)
  local n = 0
  local prev = a.pos
  for _, p in ipairs(tr) do
    -- iz kopugu (portal/kat): oncesi diger tarafta kalir, oraya donme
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
  -- lider, sonra config sirasindaki takipciler: ben kendimden onceki cevrimici olani izlerim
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
-- Gecis (kat / teleport) takibi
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

local trArriveAt = 0
local function runTransition(t, my, x)
  if not activeTr or activeTr.id ~= x.id then
    activeTr = x
    trArriveAt = 0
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
    F.status = string.format("gecise gidiyor (%s %d,%d)", tostring(x.kind or "?"), target.x, target.y)
    if x.enter then
      -- from portalin kendisiyse (eski kayit/portal pathable degil) uzerine basmaya izin ver
      return F.goTo(t, x.from, { allowUnsafeLast = true })
    end
    return F.goTo(t, target, { precision = 1 })
  end

  if trArriveAt == 0 then
    trArriveAt = t
  end
  if t - trArriveAt < cfg.transitionStagger * math.max(0, P.followerIndex - 1) then
    F.status = "gecis sirasi bekleniyor"
    return
  end
  if t - (F.trAt or 0) < cfg.transitionRetry then
    return
  end
  F.trAt = t
  F.status = "gecis: " .. tostring(x.kind or "?")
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

--------------------------------------------------------------------------
-- Ana takip turu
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

  -- NPC ile konusuyor (70_npc) / Box-Orb aliyor (75_pickup): hareketi o yonetir
  if P.Npc and P.Npc.busy then
    F.status = P.Npc.status
    return
  end
  if P.Pickup and P.Pickup.busy then
    F.status = P.Pickup.status
    return
  end

  local akey = (ctl.mode == "chain") and chainAnchor() or P.leaderKey
  local a = P.memberInfo(akey)
  if not a then
    if lostAt == 0 then
      lostAt = t
    end
    F.status = "lider kayip"
    if t - lostAt > cfg.lostHoldMs then
      stopWalking()
    end
    return
  end
  lostAt = 0

  -- farkli kat / ekran disi uzak / ayni katta ama yol yok (duvar arkasina portal) -> liderin gecisini kullan
  local x = pickTransition(akey, my, a.pos)
  local far = a.pos.z ~= my.z or (not a.visible and P.dist(a.pos, my) > 7)
  if x and not far and not (activeTr and activeTr.id == x.id) then
    -- yuruyerek yol portaldan cok uzun degilse yuru; degilse liderin yaptigini yap (portal)
    local path = findPath(my, a.pos, cfg.maxPath, { ignoreCreatures = true, precision = 1 })
    local via = P.dist(my, x.from) + 1 + P.dist(x.to, a.pos)
    if path and #path <= via + 4 then
      x = nil
    end
  end
  if x then
    return runTransition(t, my, x)
  end
  if a.pos.z ~= my.z then
    F.status = "kat farkli, gecis yok (kayit " .. #transitionsOf(akey) .. ")"
    return
  end
  activeTr = nil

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

  -- lider bana dogru yurumek istiyor (LINE/CHAIN hedefi de onunde kalabilir): yana cekil
  -- (eski V4.4.10 "yield": yana yer yoksa koridorda zincirleme one kac; ondeki uye de kacar)
  if intent and ctl.mode ~= "spread" then
    if
      inFrontCone(a.pos, adir, my)
      and (
        not dest
        or P.samePos(dest, my)
        or inFrontCone(a.pos, adir, dest)
        or inLane(a.pos, adir, dest)
        or t - M.progAt > 300 -- hedefe gidemiyor (koridor): yine de cekil
      )
    then
      local side = dodgeTile(a.pos, adir, my) or aheadTile(my, adir)
      if side then
        dest, prec = side, 0
        F.status = F.status .. " (yol ver)"
      end
    elseif inLane(a.pos, adir, my) and blockedBehind(a.pos, adir, my) then
      local ahead = laneSide(a.pos, adir, my) or aheadTile(my, adir)
      if ahead then
        dest, prec = ahead, 0
        F.status = F.status .. " (yol ac)"
      end
    end
  end

  -- on koniye asla girme: oradaysam hedefe hemen git (hedef koni disinda)
  if dest and P.samePos(dest, my) and not inFrontCone(a.pos, adir, my) then
    M.dest = nil
    return
  end
  if far then
    F.status = "lider uzak, gecis yok (kayit " .. #transitionsOf(akey) .. ")"
  end
  F.goTo(t, dest, { precision = prec or 0 })
end)
