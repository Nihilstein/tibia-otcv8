-- Box / Orb toplama (ustune basinca alinir; eski V4.4.10 kodundaki id'ler: 32612 Box, 35575 Orb).
-- Herkes ekranindaki (radius) Box/Orb'lari ve oraya yol uzunlugunu yayinlar; sahip herkeste ayni hesaplanir:
--   1) lider (pickup.leader): ulasabiliyorsa ve elle yurumuyorsa (son leaderIdleMs icinde tus yok)
--   2) yoksa ulasabilen en yakin takipci (esitlikte config uye sirasi)
-- Kapali: ctl.pickup = false, STOP/SPREAD modu, koruma bolgesi (PZ).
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

-- Lider elle yuruyor mu (tus / haritaya tiklama)
local function leaderBusy(t)
  if not P.isLeader then
    return false
  end
  local F = P.Follow
  if F and F.lastKeyAt and t - F.lastKeyAt < cfg.leaderIdleMs then
    return true
  end
  local me = P.me()
  local botWalk = (P.Roam and P.Roam.target) or t - (K.walkAt or -1e9) <= 1000 -- Gezgin/biz yuruttuk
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

-- ekrandaki Box/Orb -> { [anahtar] = {pos, cost} } (cost = yol uzunlugu, ulasilamaz -> yok)
local seen = {}
local firstSeen = {}
local function scan(my)
  local found = {}
  local r = cfg.radius
  for dx = -r, r do
    for dy = -r, r do
      local p = { x = my.x + dx, y = my.y + dy, z = my.z }
      -- merdiven/ogrenilmis portal karesindeki esyaya gitme (ustune basinca kat/yer degisir)
      if hasItem(p) and not (P.Follow and P.Follow.isUnsafe and P.Follow.isUnsafe(p, true)) then
        local cost
        if dx == 0 and dy == 0 then
          cost = 0
        else
          local path = findPath(my, p, cfg.maxPath, { ignoreCreatures = true })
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

-- herkeste ayni sonuc: lider (musaitse) > en kisa yol > uye sirasi
local order = {}
for i, m in ipairs(P.members) do
  order[m.key] = i
end
local function ownerOf(key, myCost, t)
  local best, bestCost, bestRank
  -- claim: o esyaya zaten giden aday 3 kare avantajli (secim gidip gelmesin)
  local function consider(mkey, cost, available, claim)
    if not cost or not available then
      return
    end
    if claim == key then
      cost = cost - 3
    end
    if mkey == P.leaderKey and cfg.leader then
      best, bestCost, bestRank = mkey, -1, 0 -- lider ulasabiliyorsa hep o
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
  -- yeni gorulen esya: digerlerinin yol bilgisi senkronla gelsin (2 tur), sonra sec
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
  K.busy = not P.isLeader -- takipcide takip modulu durur
  K.status = "Box/Orb aliniyor"
  if P.isLeader and (me:isWalking() or me:isAutoWalking()) then
    return -- liderin yurumesini kesme (kendi yolumuz ya da kullanicinin tiklamasi)
  end
  if P.Follow and P.Follow.goTo then
    K.walkAt = t
    -- Box/Orb karesi "pathable" degil: son adim kesilmesin (yoksa yanina gelip durur)
    P.Follow.goTo(t, best.pos, { precision = 0, allowUnsafeLast = true })
  end
end)
