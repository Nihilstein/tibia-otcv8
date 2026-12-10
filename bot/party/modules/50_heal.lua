-- Destek iyilestirme (varsayilan druid): oncelikli uye (lider) kritik -> sio,
-- birden cok yarali -> toplu heal, en dusuk canli uye -> sio. Kendi canini HealBot'a birakir.
local P = Party
local H = P.cfg.heal
if not P.isMember or not H.enabled or not P.roleIn(H.roles) then
  return
end

local priorityKey = P.key(H.priority ~= "" and H.priority or P.cfg.leader)
local lastCast = 0
local hpHist = {} -- creatureId -> {hp, at}
local burst = {} -- key -> zaman

P.on("creatureHp", function(c, hp)
  if not c:isPlayer() then
    return
  end
  local key = P.key(c:getName())
  if not P.byKey[key] then
    return
  end
  local id, t = c:getId(), P.now()
  local h = hpHist[id]
  if h and t - h.at <= H.burstWindow and h.hp - hp >= H.burstLoss then
    burst[key] = t
  end
  if not h or t - h.at > H.burstWindow then
    hpHist[id] = { hp = hp, at = t }
  end
end)

local function cast(t, text, mana)
  if not P.hasMana(mana) then
    return false
  end
  local B = P.Book
  if B then
    -- meslek listesi: seviyesi yetmeyen / kapali buyu atilmaz (exura sio 18, exura gran mas res 36)
    local e = B.entry(B.norm(text))
    if e and ((e.lvl and P.me():getLevel() < e.lvl) or not B.usable(e)) then
      return false
    end
  end
  if P.Book then
    P.Book.say(text) -- defter: bekleme/grup ogrenilir
  else
    say(text)
  end
  lastCast = t
  return true
end

local function sio(t, m)
  return cast(t, (H.sio:gsub("{name}", m.name)), H.sioMana)
end

P.every("heal", H.interval, function(t)
  if not P.ctl().heal then
    return
  end
  if t - lastCast < H.minGap or P.groupCooldown(H.cooldownGroup) then
    return
  end
  if P.Book and t - P.Book.lastSay < 250 then
    return -- oto profil az once buyu soyledi
  end
  if isInPz() then
    return
  end
  local me = P.me()
  local my = me:getPosition()
  if P.hpPercent(me) < H.selfSkipBelow then
    return
  end

  local list, massCount = {}, 0
  if P.hpPercent(me) <= H.massHp then
    massCount = 1
  end
  for _, m in ipairs(P.members) do
    if m.key ~= P.myKey then
      local c = P.creatureOf(m.key)
      if c and not c:isDead() then
        local cp = c:getPosition()
        local d = P.dist(cp, my)
        local hp = c:getHealthPercent()
        if d <= H.sioRange then
          table.insert(list, { m = m, hp = hp, urgent = burst[m.key] and t - burst[m.key] < 1500 })
        end
        if d <= H.massRadius and hp <= H.massHp then
          massCount = massCount + 1
        end
      end
    end
  end
  if #list == 0 and massCount < H.massMin then
    return
  end

  -- 1) oncelikli uye kritik / ani hasar
  for _, e in ipairs(list) do
    if e.m.key == priorityKey and (e.hp <= H.priorityCritical or (e.urgent and e.hp <= H.prioritySio)) then
      if sio(t, e.m) then
        return
      end
    end
  end
  -- 2) toplu iyilestirme
  if massCount >= H.massMin and H.mass ~= "" then
    if cast(t, H.mass, H.massMana) then
      return
    end
  end
  -- 3) en dusuk canli
  table.sort(list, function(a, b)
    return a.hp < b.hp
  end)
  for _, e in ipairs(list) do
    local limit = (e.m.key == priorityKey) and H.prioritySio or H.otherSio
    if e.hp <= limit then
      if sio(t, e.m) then
        return
      end
    end
  end
end)
