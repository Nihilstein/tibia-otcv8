-- Gezgin (sadece lider): rota dosyasi olmadan kendi gezer. Baslangic noktasina bagli SINIR YOK.
--   1) Kesif: bulundugu yerin cevresinde (roam.radius, bulamazsa 2x, sonra roam.maxRadius) minimapte
--      acilmamis yerlere yurur; geldigi yone donmemeye calisir (ileri-geri gitmesin).
--   2) Av: gordugu canavarlari bolgelere (roam.cell kare) gore sayar (isi haritasi, zamanla soner);
--      en kalabalik + en uzun suredir gidilmeyen bolgeye gider. Harita acildiktan sonra da devam eder.
--   Canavar gorunce durur ve saldirir (takipciler hedef senkronuyla vurur).
--   Durur: tusa basinca (manualPauseMs), can dusukse (minHp), kat degisince, Box/Orb alinirken.
--   Merdiven/portal/delik: F.isUnsafe ile hedef secilmez, yol ustunde kesilir (30_follow goTo).
-- Bilgi kaynagi: g_map.getMinimapColor. DIKKAT: gorulmemis kare 0 DEGIL 255 (minimap.h:46 MinimapTile
-- varsayilan color(255)); renksiz zemin de 255 (tile.cpp:472). "Goruldu" bayragi Lua'ya acik degil ->
-- ekranda gordugumuz 255'li kareleri kendimiz hatirlariz (known).
-- g_map.isWalkable ekran disinda minimap bayragina bakar (map.cpp:1037), uzun yol: findPath minimap uzerinden.
local P = Party
if not P.isLeader then
  return
end
local cfg = P.cfg.roam
local F = P.Follow
local R = { status = "kapali" }
P.Roam = R

local UNSEEN = 255
local bad = {} -- ulasilamayan hedefler: anahtar -> bu zamana kadar secme
local heat = {} -- bolge -> { h, at }
local visited = {} -- bolge -> son bulundugum zaman
local cells = {} -- gordugum bolgeler (av adaylari)
local reach = {} -- canavar id -> { ok, at }
local known, knownCount = {}, 0 -- ekranda gordugum renksiz (255) kareler: anahtar -> yurunur mu

-- ekrandaki renksiz kareleri "goruldu" say (yoksa sonsuza kadar kesif hedefi olurlar)
local function markTile(p)
  if g_map.getMinimapColor(p) == UNSEEN then
    local k = P.posKey(p)
    if known[k] == nil then
      knownCount = knownCount + 1
      if knownCount > 60000 then -- tasmasin
        known, knownCount = {}, 1
      end
    end
    local tile = g_map.getTile(p)
    known[k] = tile ~= nil and tile:isWalkable(true)
  end
end
-- lp: son isaretledigim konum; 1-2 kare yurunduyse sadece ekrana yeni giren kenar seritleri
local function markScreen(my, lp)
  if lp and lp.z == my.z and P.dist(lp, my) <= 2 then
    if my.x ~= lp.x then
      local sx = my.x > lp.x and 1 or -1
      for x = lp.x + 8 * sx + sx, my.x + 8 * sx, sx do
        for dy = -6, 6 do
          markTile({ x = x, y = my.y + dy, z = my.z })
        end
      end
    end
    if my.y ~= lp.y then
      local sy = my.y > lp.y and 1 or -1
      for y = lp.y + 6 * sy + sy, my.y + 6 * sy, sy do
        for dx = -8, 8 do
          markTile({ x = my.x + dx, y = y, z = my.z })
        end
      end
    end
    return
  end
  for dx = -8, 8 do
    for dy = -6, 6 do
      local p = { x = my.x + dx, y = my.y + dy, z = my.z }
      if g_map.getMinimapColor(p) == UNSEEN then
        local k = P.posKey(p)
        if known[k] == nil then
          knownCount = knownCount + 1
          if knownCount > 60000 then -- tasmasin
            known, knownCount = {}, 1
          end
        end
        local tile = g_map.getTile(p)
        known[k] = tile ~= nil and tile:isWalkable(true)
      end
    end
  end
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
      if col and col ~= UNSEEN then
        if tile:isWalkable(true) then
          colorWalk[col] = math.min(1000, (colorWalk[col] or 0) + 1)
        else
          colorBlock[col] = math.min(1000, (colorBlock[col] or 0) + 1)
        end
      end
      cells[math.floor(p.x / cfg.cell) .. "," .. math.floor(p.y / cfg.cell) .. "," .. p.z] = true
    end
  end
end
R.colorWalk = colorWalk

-- col: karenin minimap rengi (cagiran zaten okuduysa; tek sorgu)
local function openCol(p, col)
  local kn = nil
  if col == UNSEEN then
    kn = known[P.posKey(p)]
    if kn == nil then
      return false
    end
  end
  if F.unsafeByColor(p, col) then
    return false
  end
  if P.dist(p, P.me():getPosition()) <= 7 then
    local tile = g_map.getTile(p)
    if tile then
      return tile:isPathable() and tile:isWalkable(true)
    end
  end
  if col == UNSEEN then
    return kn == true
  end
  return (colorWalk[col] or 0) > (colorBlock[col] or 0) and g_map.isWalkable(p, true)
end
local function open(p)
  return openCol(p, g_map.getMinimapColor(p))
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
  local live = {}
  for _, c in ipairs(g_map.getSpectators(my, false)) do
    if c:isMonster() and not c:isDead() then
      local k = cellOf(c:getPosition())
      live[k] = true
      heat[k] = { h = math.min(50, heatOf(k, t) + 1), at = t }
    end
  end
  -- ekranda gordugum ama canavarsiz bolge artik sicak degil (olmus/gitmis canavarlarin bolgesine
  -- tekrar tekrar gidip gelmesin: iki eski sicak bolge arasinda ping-pong)
  local cs = cfg.cell
  for k in pairs(heat) do
    if not live[k] then
      local cx, cy, cz = k:match("^(-?%d+),(-?%d+),(-?%d+)$")
      cx, cy, cz = tonumber(cx), tonumber(cy), tonumber(cz)
      local mx, my2 = cx and cx * cs + cs / 2, cy and cy * cs + cs / 2
      if cz == my.z and mx and math.abs(mx - my.x) <= 6 and math.abs(my2 - my.y) <= 4 then
        heat[k] = nil
      end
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

local ignore = {} -- saldirisi ilerlemeyen canavar id -> bu zamana kadar secme
local function nearestMonster(t, my)
  local list = {}
  for _, c in ipairs(g_map.getSpectators(my, false)) do
    local cp = c:getPosition()
    if
      c:isMonster()
      and not c:isDead()
      and cp
      and cp.z == my.z
      and P.dist(cp, my) <= cfg.fightRange
      and (ignore[c:getId()] or 0) < t
    then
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

-- kesif siniri: acik kare; 4 yonden birinde (acik karelerden gecerek) en fazla `reach` karede
-- gorulmemis kare var. Seyrek tarama (adim > 1) ince siniri da kacirmasin diye isin ile bakilir.
local function nearUnseen(p, reachN)
  for d = 0, 3 do
    local q = p
    for _ = 1, reachN do
      q = P.offset(q, d)
      local col = g_map.getMinimapColor(q)
      if col == UNSEEN and known[P.posKey(q)] == nil then
        return true
      end
      if not openCol(q, col) then
        break
      end
    end
  end
  return false
end
local function isFrontier(p, reachN)
  return open(p) and nearUnseen(p, reachN or 1)
end
R.isFrontier = isFrontier

local function pathLimit(my, p)
  return math.min(cfg.maxRadius * 2, math.max(cfg.maxPath, P.dist(my, p) * 2 + 10))
end

-- ulasilamayan hedef: cevresindeki 3x3 blok 5 dk secilmez (duvar arkasi sinir kumesi tek tek denenmesin)
local badBlock = {}
local stuckN = {} -- blok -> takilma sayisi
local function blockKey(p)
  return math.floor(p.x / 3) .. "," .. math.floor(p.y / 3) .. "," .. p.z
end
local function isBad(t, p)
  return (bad[P.posKey(p)] or 0) >= t or (badBlock[blockKey(p)] or 0) >= t
end

local function tryTargets(t, my, cands)
  table.sort(cands, function(a, b)
    return a.s < b.s
  end)
  local tried = 0
  for i = 1, #cands do
    local p = cands[i].p
    if not isBad(t, p) then
      if findPath(my, p, pathLimit(my, p), { ignoreCreatures = true, precision = 1 }) then
        return p
      end
      badBlock[blockKey(p)] = t + 300000
      tried = tried + 1
      if tried >= 6 then
        break
      end
    end
  end
  return nil
end

-- geldigi yone geri donus cezasi (ileri-geri gitmesin)
local function backPenalty(my, p)
  local h = R.heading
  if not h then
    return 0
  end
  local dot = (p.x - my.x) * h.x + (p.y - my.y) * h.y
  return dot < 0 and cfg.backPenalty or 0
end

-- Sinir kareleri kumesi (artimli): yurudukce ekrana yeni giren kenar seridi kontrol edilir. Hedef secimi
-- once bu kumeden (sadece Lua, mesafe sirasi) en yakin birkacini dogrular; bos ise tam halka taramasi
-- (baslangic / onceki oturumdan minimapte acik alan). Eskiden her secimde binlerce kare minimap'ten
-- yeniden sorgulaniyordu (tur basina binlerce cagri -> "Slow macro", takilarak yuruyus).
local fset, fcount = {}, 0
local lastSeenPos = nil
local function fkey(p)
  return (p.z * 65536 + p.x) * 65536 + p.y
end
local function fadd(p)
  local k = fkey(p)
  if not fset[k] then
    fcount = fcount + 1
    if fcount > 30000 then
      fset, fcount = {}, 1
    end
    fset[k] = { x = p.x, y = p.y, z = p.z }
  end
end
local function checkTile(p)
  if isFrontier(p, cfg.step) then
    fadd(p)
  end
end
local function noteFrontier(_, my)
  local lp = lastSeenPos
  if lp and lp.z == my.z and lp.x == my.x and lp.y == my.y then
    return
  end
  lastSeenPos = P.copyPos(my)
  if not lp or lp.z ~= my.z or P.dist(lp, my) > 2 then
    for dx = -8, 8, 2 do
      for dy = -6, 6, 2 do
        checkTile({ x = my.x + dx, y = my.y + dy, z = my.z })
      end
    end
    return
  end
  -- yeni giren kenar seritleri (yuruyus yonunde)
  if my.x ~= lp.x then
    local x = my.x + (my.x > lp.x and 7 or -7)
    for dy = -6, 6 do
      checkTile({ x = x, y = my.y + dy, z = my.z })
    end
  end
  if my.y ~= lp.y then
    local y = my.y + (my.y > lp.y and 5 or -5)
    for dx = -8, 8 do
      checkTile({ x = my.x + dx, y = y, z = my.z })
    end
  end
end
R.frontierSet = function()
  return fset, fcount
end

-- kumeden aday: en yakin (puan sirasi) gecerli 8 sinir; gecersizleri kumeden sil
local function setCandidates(t, my)
  local list = {}
  for k, p in pairs(fset) do
    if p.z == my.z then
      local d = P.dist(p, my)
      if d <= cfg.maxRadius and d > 1 then
        table.insert(list, { k = k, p = p, s = d + math.random() * 3 + backPenalty(my, p) })
      end
    end
  end
  table.sort(list, function(a, b)
    return a.s < b.s
  end)
  local cands, checked = {}, 0
  for _, c in ipairs(list) do
    if #cands >= 8 or checked >= 40 then
      break
    end
    checked = checked + 1
    if not isFrontier(c.p, cfg.step) then
      fset[c.k] = nil
      fcount = fcount - 1
    elseif not isBad(t, c.p) then
      table.insert(cands, c)
    end
  end
  return cands
end

-- once yakin cevre, bulamazsa genisler (baslangic noktasina bagli degil: nereye gittiyse orasi).
-- Tur basina tek halka taranir (buyuk halka agir: "Slow macro" olmasin); "aranıyor" icin true doner.
local ringNext = 1
local function pickFrontier(t, my)
  local rings = {
    { r = cfg.radius, st = cfg.step },
    { r = math.min(cfg.maxRadius, cfg.radius * 2), st = cfg.step + 1 },
    { r = cfg.maxRadius, st = cfg.step + 3 },
  }
  -- hizli yol: artimli sinir kumesi
  if ringNext == 1 then
    local sc = setCandidates(t, my)
    if #sc > 0 then
      R.frontier = #sc
      local p = tryTargets(t, my, sc)
      if p then
        return p, false
      end
    end
  end
  -- son tam taramada hic sinir yoktu (harita acik): bir sure sadece yakin halka, beklemeden ava
  if ringNext > 1 and t < (R.noFrontierUntil or 0) then
    ringNext = 1
    return nil, false
  end
  local ring = rings[ringNext]
  if not ring then
    ringNext = 1
    return nil, false
  end
  local cands = {}
  local inner = ringNext > 1 and rings[ringNext - 1].r or -1
  for x = my.x - ring.r, my.x + ring.r, ring.st do
    for y = my.y - ring.r, my.y + ring.r, ring.st do
      local p = { x = x, y = y, z = my.z }
      if P.dist(p, my) > inner - ring.st and not isBad(t, p) and isFrontier(p, ring.st) then
        fadd(p)
        local s = P.dist(p, my) + math.random() * 3 + backPenalty(my, p)
        table.insert(cands, { p = p, s = s })
      end
    end
  end
  R.frontier = #cands
  local p = #cands > 0 and tryTargets(t, my, cands) or nil
  if p then
    ringNext = 1
    return p, false
  end
  ringNext = ringNext + 1
  if rings[ringNext] and rings[ringNext].r > ring.r and t >= (R.noFrontierUntil or 0) then
    return nil, true -- sonraki turda daha genis halka
  end
  if ringNext > #rings then
    R.noFrontierUntil = t + 60000
  end
  ringNext = 1
  return nil, false
end

-- av: isi + gidilmeyen sure; bolgenin ortasina en yakin acik kare (gordugum butun bolgeler)
local function pickHunt(t, my)
  local cands = {}
  local cs = cfg.cell
  local here = math.floor(my.x / cs) .. "," .. math.floor(my.y / cs) .. "," .. my.z
  for k in pairs(cells) do
    local cx, cy, cz = k:match("^(-?%d+),(-?%d+),(-?%d+)$")
    cx, cy, cz = tonumber(cx), tonumber(cy), tonumber(cz)
    local center = cx and { x = cx * cs + math.floor(cs / 2), y = cy * cs + math.floor(cs / 2), z = cz }
    if center and cz == my.z and k ~= here and P.dist(center, my) <= cfg.maxRadius then
      local best
      for rr = 0, math.floor(cs / 2) do
        for dx = -rr, rr do
          for dy = -rr, rr do
            if not best and (math.abs(dx) == rr or math.abs(dy) == rr) then
              local p = { x = center.x + dx, y = center.y + dy, z = cz }
              if open(p) and not isBad(t, p) then
                best = p
              end
            end
          end
        end
      end
      if best then
        local idle = (t - (visited[k] or (R.startedAt or 0))) / 60000 -- dakika
        -- en uzun suredir gidilmeyen bolge once (tur); canavar goruldugu bolge (isi) one gecer
        local score = heatOf(k, t) * 10 + math.min(idle, 60) - P.dist(best, my) * 0.02
        table.insert(cands, { p = best, s = -score })
      end
    end
  end
  return tryTargets(t, my, cands)
end

local notePz, pzExit
-- PZ karelerini istemci bilmez (kare bayragi sadece harita dosyasindan; sunucu yollamaz).
-- Ogrenilir: bastigim karede isInPz() + o karenin minimap rengi (spawn platformu genelde ayri renk).
local pzKnown = {} -- anahtar -> true (PZ) / false
local pzColor, okColor = {}, {}
notePz = function(p, inPz)
  local k = P.posKey(p)
  if pzKnown[k] ~= inPz then
    pzKnown[k] = inPz
    local col = g_map.getMinimapColor(p)
    if col and col ~= UNSEEN then
      local tbl = inPz and pzColor or okColor
      tbl[col] = (tbl[col] or 0) + 1
    end
  end
end
R.pzKnown = pzKnown

-- en yakin bos, yurunur, PZ oldugu bilinmeyen kare; PZ rengindekiler (platform) cezali, canavar yani iyi
pzExit = function(t, my)
  local best, bestS
  local mons = {}
  for _, c in ipairs(g_map.getSpectators(my, false)) do
    local cp = c:isMonster() and not c:isDead() and c:getPosition()
    if cp and cp.z == my.z then
      table.insert(mons, cp)
    end
  end
  local function adj(p)
    local n = 0
    for _, cp in ipairs(mons) do
      if P.dist(cp, p) <= 1 then
        n = n + 1
      end
    end
    return n
  end
  for dx = -8, 8 do
    for dy = -6, 6 do
      local p = { x = my.x + dx, y = my.y + dy, z = my.z }
      local k = P.posKey(p)
      local tile = (dx ~= 0 or dy ~= 0) and pzKnown[k] ~= true and g_map.getTile(p)
      if tile and tile:isWalkable(false) and not F.isUnsafe(p) and not isBad(t, p) then
        local col = g_map.getMinimapColor(p)
        local s = P.dist(my, p)
        if (pzColor[col] or 0) > (okColor[col] or 0) then
          s = s + 10
        end
        if pzKnown[k] == false then
          s = s - 2
        end
        s = s - math.min(3, adj(p)) * 0.5
        if not bestS or s < bestS then
          best, bestS = p, s
        end
      end
    end
  end
  if best and not findPath(my, best, 20, { precision = 0 }) then
    badBlock[blockKey(best)] = t + 5000
    return nil
  end
  return best
end

-- saldirirken sunucu takibi PZ'ye soktu (canavar PZ'nin obur yaninda): geri cikinca yine takip edip
-- girer (dongu). Onun yerine PZ icinden canavarin PZ olmayan bir komsu karesine gec.
local function pzSide(t, my, id)
  local c = g_map.getCreatureById(id)
  local cp = c and not c:isDead() and c:getPosition()
  if not cp or cp.z ~= my.z or P.dist(cp, my) > 10 then
    return nil
  end
  local best, bestN
  for dx = -1, 1 do
    for dy = -1, 1 do
      local p = { x = cp.x + dx, y = cp.y + dy, z = cp.z }
      local tile = (dx ~= 0 or dy ~= 0) and pzKnown[P.posKey(p)] ~= true and g_map.getTile(p)
      if tile and tile:isWalkable(false) and not F.isUnsafe(p) then
        local path = findPath(my, p, 20, { precision = 0 })
        if path and (not bestN or #path < bestN) then
          best, bestN = p, #path
        end
      end
    end
  end
  return best
end

local attackAt = 0
P.every("roam", 300, function(t)
  local ctl = P.ctl()
  if not ctl.roam or ctl.mode == "stop" then
    if R.z then
      R.z, R.target, R.heading = nil, nil, nil
    end
    R.status = ctl.roam and "STOP modu" or "kapali"
    return
  end
  local me = P.me()
  local my = me:getPosition()
  if not my then
    return
  end
  if not R.z then
    R.z, R.startedAt, R.target = my.z, t, nil
  end
  updateHeat(t, my)
  -- ekran isaretleme: yurudukce yeni kenar seridi, 3 sn'de bir tam ekran (yeni gorunen/degisen kareler)
  local lm = R.lastMark
  if not lm or lm.x ~= my.x or lm.y ~= my.y or lm.z ~= my.z or t - (R.lastMarkAt or -1e9) > 3000 then
    local full = t - (R.lastMarkAt or -1e9) > 3000
    markScreen(my, not full and lm or nil)
    R.lastMark = P.copyPos(my)
    if full then
      R.lastMarkAt = t
    end
  end
  learnColors(t, my)
  noteFrontier(t, my)
  visited[cellOf(my)] = t

  if my.z ~= R.z then
    -- teleport / gecis sonrasi yeni katta devam (merdivene gezgin kendisi girmez: F.isUnsafe)
    R.z, R.target, R.heading, R.fight = my.z, nil, nil, nil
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
  if P.botOn(CaveBot) then
    R.status = "CaveBot acik: Gezgin icin kapat"
    return
  end

  -- koruma alani (teleport varisi gibi): saldiri reddedilir -> PZ olmayan bos kareye cik
  local inPz = isInPz()
  notePz(my, inPz)
  if inPz and R.lastAtk and t - R.lastAtk.at < 2000 and not R.pzChase then
    R.pzChase = { id = R.lastAtk.id, at = t }
  end
  local pc = R.pzChase
  if pc and t - pc.at > cfg.pzChaseMs then
    ignore[pc.id] = t + 30000 -- karsiya gecilemedi: bir sure baska canavar
    R.pzChase, pc = nil, nil
  end
  if inPz and pc then
    local side = pzSide(t, my, pc.id)
    if side then
      R.status = string.format("PZ: canavarin obur yanina geciyor -> %d,%d", side.x, side.y)
      R.target = nil
      F.goTo(t, side, { precision = 0 })
      return
    end
    ignore[pc.id] = t + 30000
    R.pzChase = nil
  end
  -- yururken PZ'den geciyorsam (hedef PZ disinda) geri donme: hedefe devam (yoksa gir-cik dongusu)
  local passing = R.target and pzKnown[P.posKey(R.target)] ~= true
  if inPz and not passing then
    local out = pzExit(t, my)
    if out then
      R.status = string.format("koruma alani: disari cikiyor -> %d,%d", out.x, out.y)
      R.target = nil
      F.goTo(t, out, { precision = 0 })
      return
    end
  end

  -- savas: hedef varsa ya da yakinda ulasilabilir canavar varsa yurume
  local att = g_game.getAttackingCreature()
  if att and not att:isDead() and not att:isRemoved() then
    R.lastAtk = { id = att:getId(), at = t }
    local cp0 = att:getPosition()
    if R.pzChase and R.pzChase.id == att:getId() and not inPz and cp0 and P.dist(my, cp0) <= 1 then
      R.pzChase = nil -- karsi taraftan, yanindan vuruyor
    end
    -- ilerleme yok (can inmiyor, yaklasamiyoruz, yaninda degiliz) -> ulasilamiyor: birak, gezmeye devam
    local f = R.fight
    local ap, ahp = att:getPosition(), att:getHealthPercent()
    local d = ap and P.dist(my, ap) or 99
    if not f or f.id ~= att:getId() then
      f = { id = att:getId(), at = t, hp = ahp, d = d }
      R.fight = f
    elseif ahp < f.hp or d < f.d or d <= 1 then -- yanindaysa vuruyordur
      f.at, f.hp, f.d = t, math.min(f.hp, ahp), math.min(f.d, d)
    end
    if t - f.at > cfg.fightStuckMs then
      ignore[f.id] = t + 30000
      R.fight = nil
      pcall(g_game.cancelAttack)
    else
      R.status = "savas"
      return
    end
  end
  local mob = not isInPz() and nearestMonster(t, my)
  if mob then
    R.status = "savas"
    if cfg.attack and t - attackAt > 500 then
      attackAt = t
      -- sunucu saldiriyi hep iptal ediyorsa (gorus yok, ulasilamaz) yerinde sonsuza kadar bekleme
      local id = mob:getId()
      local tries = R.tries
      if not tries or tries.id ~= id or t - tries.at > 10000 then
        tries = { id = id, n = 0, at = t }
        R.tries = tries
      end
      tries.n = tries.n + 1
      if tries.n >= 6 and t - tries.at > 2500 then
        ignore[id] = t + 30000
        R.tries = nil
        return
      end
      if cfg.chase and g_game.getChaseMode() ~= 1 then
        g_game.setChaseMode(1) -- yakin dovus: hedefe yuru
      end
      g_game.attack(mob)
      R.lastAtk = { id = id, at = t }
    end
    return
  end

  -- hedef: vardiysa / takildiysa yenisini sec
  if R.target then
    local d = P.dist(my, R.target)
    if d <= 1 then
      R.target = nil
    elseif R.kind == "kesif" and t - R.pickedAt > 1000 and not isFrontier(R.target, cfg.step + 2) then
      R.target = nil -- sinir yolda acildi: beklemeden sonrakine
    elseif d < (R.bestD or 1e9) then
      R.bestD, R.progressAt = d, t
    elseif t - R.progressAt > cfg.stuckMs then
      -- ulasilamadi: blogu sec(me), her takilmada sure katlanir (1, 2, 4 ... 30 dk) -> geri donup ayni yerde takilmasin
      local bk = blockKey(R.target)
      -- teshis (oyunda takilma bildirimi icin): nerede, nereye, yanimda kim var
      local near = {}
      for _, c in ipairs(g_map.getSpectators(my, false)) do
        local cp = c:getPosition()
        if cp and cp.z == my.z and P.dist(cp, my) <= 1 and c ~= P.me() then
          table.insert(near, c:getName())
        end
      end
      P.log(
        string.format(
          "Gezgin takildi: %s %d,%d -> %d,%d (%d sn ilerleme yok), yanimda: %s, takip: %s",
          tostring(R.kind),
          my.x,
          my.y,
          R.target.x,
          R.target.y,
          math.floor((t - R.progressAt) / 1000),
          #near > 0 and table.concat(near, ",") or "-",
          tostring(P.Follow and P.Follow.move and P.Follow.move.dest and "yuruyor" or "-")
        ),
        "roam:stuck",
        5000
      )
      stuckN[bk] = (stuckN[bk] or 0) + 1
      badBlock[bk] = t + math.min(1800000, 60000 * 2 ^ (stuckN[bk] - 1))
      bad[P.posKey(R.target)] = t + 60000
      R.target = nil
    end
  end
  if not R.target then
    local p, searching = pickFrontier(t, my)
    R.kind = "kesif"
    if searching then
      R.status = "kesif: daha genis alanda sinir araniyor"
      return
    end
    if not p then
      p = pickHunt(t, my)
      R.kind = "av"
    end
    if not p then
      R.status = "gidecek yer yok"
      return
    end
    R.target, R.bestD, R.progressAt, R.pickedAt = p, P.dist(my, p), t, t
    R.heading = { x = p.x - my.x, y = p.y - my.y }
  end
  R.status = string.format(
    "%s -> %d,%d (sinir %d)",
    R.kind == "kesif" and "kesif" or "av",
    R.target.x,
    R.target.y,
    R.frontier or 0
  )
  F.goTo(t, R.target, { precision = 1, maxPath = pathLimit(my, R.target) })
end)
