-- Gezgin (sadece lider): rota dosyasi olmadan kendi gezer.
--   1) Kesif: baslangic noktasi cevresinde (roam.radius) minimapte acilmamis yerlerin kenarina yurur.
--   2) Av: gordugu canavarlari bolgelere (roam.cell kare) gore sayar (isi haritasi, zamanla soner);
--      en kalabalik + en uzun suredir gidilmeyen bolgeye gider. Harita acildiktan sonra da devam eder.
--   Canavar gorunce durur ve saldirir (takipciler hedef senkronuyla vurur).
--   Durur: tusa basinca (manualPauseMs), can dusukse (minHp), kat degisince, Box/Orb alinirken.
--   Merdiven/portal/delik: F.isUnsafe ile hedef secilmez, yol ustunde kesilir (30_follow goTo).
-- Bilgi kaynagi: g_map.getMinimapColor (0 = gorulmedi) + g_map.isWalkable (map.cpp:1014-1045:
-- ekran disinda minimap bayraklarini kullanir), uzun yol: g_map.findPath minimap uzerinden (map.cpp:934).
local P = Party
if not P.isLeader then
  return
end
local cfg = P.cfg.roam
local F = P.Follow
local R = { status = "kapali" }
P.Roam = R

local bad = {} -- ulasilamayan hedefler: anahtar -> bu zamana kadar secme
local heat = {} -- bolge -> { h, at }
local visited = {} -- bolge -> son bulundugum zaman
local reach = {} -- canavar id -> { ok, at }

local function seen(p)
  return g_map.getMinimapColor(p) ~= 0
end

-- Ekran disinda isWalkable sadece NotPathable bayragina bakar (map.cpp:1037): duvar da "yurunur"
-- gorunebilir. Ekrandaki karelerden hangi minimap renginin yurunur oldugunu ogren.
local colorWalk, colorBlock = {}, {}
local learnAt = -1e9
local function learnColors(t, my)
  if t - learnAt < 2000 then
    return
  end
  learnAt = t
  for dx = -7, 7 do
    for dy = -5, 5 do
      local p = { x = my.x + dx, y = my.y + dy, z = my.z }
      local tile = g_map.getTile(p)
      local col = tile and g_map.getMinimapColor(p)
      if col and col ~= 0 then
        if tile:isWalkable(true) then
          colorWalk[col] = math.min(1000, (colorWalk[col] or 0) + 1)
        else
          colorBlock[col] = math.min(1000, (colorBlock[col] or 0) + 1)
        end
      end
    end
  end
end
R.colorWalk = colorWalk

local function open(p)
  local col = g_map.getMinimapColor(p)
  if col == 0 or F.isUnsafe(p) then
    return false
  end
  if P.dist(p, P.me():getPosition()) <= 7 then
    local tile = g_map.getTile(p)
    if tile then
      return tile:isWalkable(true)
    end
  end
  return (colorWalk[col] or 0) > (colorBlock[col] or 0) and g_map.isWalkable(p, true)
end
local function cellOf(p)
  return math.floor(p.x / cfg.cell) .. "," .. math.floor(p.y / cfg.cell) .. "," .. p.z
end
local function heatOf(k, t)
  local h = heat[k]
  if not h then
    return 0
  end
  return h.h * 0.5 ^ ((t - h.at) / cfg.heatHalfLifeMs)
end

-- her saniye: gorunen canavarlar bolgelerine isi ekler
local heatAt = -1e9
local function updateHeat(t, my)
  if t - heatAt < 1000 then
    return
  end
  heatAt = t
  for _, c in ipairs(g_map.getSpectators(my, false)) do
    if c:isMonster() and not c:isDead() then
      local k = cellOf(c:getPosition())
      heat[k] = { h = math.min(50, heatOf(k, t) + 1), at = t }
    end
  end
end

local function reachable(t, my, c)
  local r = reach[c:getId()]
  if r and t - r.at < 3000 then
    return r.ok
  end
  local ok = findPath(my, c:getPosition(), 20, { ignoreCreatures = true, precision = 1 }) ~= nil
  reach[c:getId()] = { ok = ok, at = t }
  return ok
end

local function nearestMonster(t, my)
  local list = {}
  for _, c in ipairs(g_map.getSpectators(my, false)) do
    local cp = c:getPosition()
    if c:isMonster() and not c:isDead() and cp and cp.z == my.z and P.dist(cp, my) <= cfg.fightRange then
      table.insert(list, { c = c, d = P.dist(cp, my) })
    end
  end
  table.sort(list, function(a, b)
    return a.d < b.d
  end)
  for i = 1, math.min(3, #list) do
    if reachable(t, my, list[i].c) then
      return list[i].c
    end
  end
  return nil
end

-- kesif siniri: gorulmus, yurunur, komsusu gorulmemis kare
local function isFrontier(p)
  if not open(p) then
    return false
  end
  for d = 0, 3 do
    if not seen(P.offset(p, d)) then
      return true
    end
  end
  return false
end

local function tryTargets(t, my, cands)
  table.sort(cands, function(a, b)
    return a.s < b.s
  end)
  for i = 1, math.min(4, #cands) do
    local p = cands[i].p
    if findPath(my, p, cfg.maxPath, { ignoreCreatures = true, precision = 1 }) then
      return p
    end
    bad[P.posKey(p)] = t + 60000
  end
  return nil
end

local function pickFrontier(t, my)
  local a, r, st = R.anchor, cfg.radius, cfg.step
  local cands, opened = {}, 0
  for x = a.x - r, a.x + r, st do
    for y = a.y - r, a.y + r, st do
      local p = { x = x, y = y, z = a.z }
      if open(p) then
        opened = opened + 1
        if isFrontier(p) and (bad[P.posKey(p)] or 0) < t then
          table.insert(cands, { p = p, s = P.dist(p, my) + math.random() * 3 })
        end
      end
    end
  end
  R.frontier, R.opened = #cands, opened
  return tryTargets(t, my, cands)
end

-- av: isi + gidilmeyen sure; bolgenin ortasina en yakin acik kare
local function pickHunt(t, my)
  local a, r = R.anchor, cfg.radius
  local cands = {}
  local cs = cfg.cell
  for cx = math.floor((a.x - r) / cs), math.floor((a.x + r) / cs) do
    for cy = math.floor((a.y - r) / cs), math.floor((a.y + r) / cs) do
      local k = cx .. "," .. cy .. "," .. a.z
      local center = { x = cx * cs + math.floor(cs / 2), y = cy * cs + math.floor(cs / 2), z = a.z }
      local best
      for rr = 0, math.floor(cs / 2) do
        for dx = -rr, rr do
          for dy = -rr, rr do
            if not best and (math.abs(dx) == rr or math.abs(dy) == rr) then
              local p = { x = center.x + dx, y = center.y + dy, z = a.z }
              if open(p) and (bad[P.posKey(p)] or 0) < t then
                best = p
              end
            end
          end
        end
      end
      if best and k ~= cellOf(my) then
        local idle = (t - (visited[k] or (R.startedAt or 0))) / 60000 -- dakika
        local score = heatOf(k, t) * 10 + math.min(idle, 10) - P.dist(best, my) * 0.05
        table.insert(cands, { p = best, s = -score })
      end
    end
  end
  return tryTargets(t, my, cands)
end

local attackAt = 0
P.every("roam", 300, function(t)
  local ctl = P.ctl()
  if not ctl.roam or ctl.mode == "stop" then
    if R.anchor then
      R.anchor, R.target = nil, nil
    end
    R.status = ctl.roam and "STOP modu" or "kapali"
    return
  end
  local me = P.me()
  local my = me:getPosition()
  if not my then
    return
  end
  if not R.anchor then
    R.anchor, R.startedAt, R.target = P.copyPos(my), t, nil
  end
  updateHeat(t, my)
  learnColors(t, my)
  visited[cellOf(my)] = t

  if my.z ~= R.anchor.z then
    R.status = "kat degisti, durdu (kapat-ac: burada baslar)"
    return
  end
  if P.hpPercent(me) < cfg.minHp then
    R.status = "can dusuk, bekliyor"
    return
  end
  if F.lastKeyAt and t - F.lastKeyAt < cfg.manualPauseMs then
    R.status, R.target = "elle yuruyorsun, bekliyor", nil
    return
  end
  if P.Pickup and P.Pickup.target then
    R.status = "Box/Orb"
    return
  end
  if type(CaveBot) == "table" and CaveBot.isOn and CaveBot.isOn() then
    R.status = "CaveBot acik: Gezgin icin kapat"
    return
  end

  -- savas: hedef varsa ya da yakinda ulasilabilir canavar varsa yurume
  local att = g_game.getAttackingCreature()
  if att and not att:isDead() and not att:isRemoved() then
    R.status = "savas"
    return
  end
  local mob = nearestMonster(t, my)
  if mob then
    R.status = "savas"
    if cfg.attack and t - attackAt > 500 then
      attackAt = t
      if cfg.chase and g_game.getChaseMode() ~= 1 then
        g_game.setChaseMode(1) -- yakin dovus: hedefe yuru
      end
      g_game.attack(mob)
    end
    return
  end

  -- hedef: vardiysa / takildiysa yenisini sec
  if R.target then
    local d = P.dist(my, R.target)
    if d <= 1 then
      R.target = nil
    elseif d < (R.bestD or 1e9) then
      R.bestD, R.progressAt = d, t
    elseif t - R.progressAt > cfg.stuckMs then
      bad[P.posKey(R.target)] = t + 60000
      R.target = nil
    end
  end
  if not R.target then
    local p = pickFrontier(t, my)
    R.kind = "kesif"
    if not p then
      p = pickHunt(t, my)
      R.kind = "av"
    end
    if not p then
      R.status = "gidecek yer yok"
      return
    end
    R.target, R.bestD, R.progressAt = p, P.dist(my, p), t
  end
  R.status = string.format(
    "%s -> %d,%d (sinir %d)",
    R.kind == "kesif" and "kesif" or "av",
    R.target.x,
    R.target.y,
    R.frontier or 0
  )
  F.goTo(t, R.target, { precision = 1 })
end)
