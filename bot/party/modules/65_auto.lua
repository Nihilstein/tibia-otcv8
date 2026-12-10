-- Oto kullanim (55_book defterinden, karakterin kendi buyuleri):
--   1) kendi cani: healRuneHp altinda heal rune, healLow altinda en guclu, healHigh altinda en ucuz heal
--   2) saldiri (panel "Oto saldiri"): etrafta areaMin+ canavar -> alan buyusu; hedefin etrafinda
--      areaMin+ -> alan rune; hedef menzilde -> tek hedef buyu (en guclu once), dalga/isin hedef
--      duz hizadaysa (once doner), yoksa tek hedef rune. Baska oyuncu olsa da atar (kullanici istegi).
--   3) haste yoksa haste, savasta recovery (utura).
-- Lider (sen oynuyorsun) icin kapali: profile.leader = true ile acilir.
local P = Party
if not P.isMember then
  return
end
local cfg = P.cfg.profile or {}
local B = P.Book
if not B or cfg.enabled == false or (P.isLeader and not cfg.leader) then
  if not P.isLeader then
    P.warn(
      not B and "Oto profil calismiyor: buyu defteri (55_book) yuklenemedi" or "Oto profil kapali (profile.enabled)"
    )
  end
  return
end
local A = { status = "" }
P.Auto = A

local DEF_CD = { [1] = 2000, [2] = 1000, [3] = 2000 }

-- hazir mi; degilse sebep (panel/konsol teshisi)
local function ready(e, t)
  if not B.usable(e) then
    return false, "kapali:" .. tostring(e.off)
  end
  local me = P.me()
  if e.lvl and not e.rune and me:getLevel() < e.lvl then
    return false, "seviye " .. me:getLevel() .. "<" .. e.lvl
  end
  if e.needMana and me:getMana() < e.needMana then
    return false, "mana " .. me:getMana() .. "<" .. e.needMana
  end
  if e.mana and not e.rune and not P.hasMana(e.mana) then
    return false, "mana " .. me:getMana() .. "<" .. e.mana
  end
  if e.manaPct and P.manaPercent() < e.manaPct then
    return false, "mana %" .. P.manaPercent() .. "<" .. e.manaPct
  end
  if t - (e._last or -1e9) < (e.cd or DEF_CD[e.grp or 0] or 2000) then
    return false, "bekleme"
  end
  if e.grp and (B.gcdUntil[e.grp] or 0) > t then
    return false, "grup bekleme"
  end
  if e.rune and e.have == false then
    return false, "rune yok"
  end
  return true
end
A.ready = ready

local function isSelfHeal(e)
  if e.rune or e.grp ~= 2 then
    return false
  end
  if e.selfHeal then
    return true
  end
  local w = e.w or ""
  return w:find("^exura") ~= nil and not w:find("sio") and not w:find(" mas")
end

local function byPower(a, b)
  if (a.lvl or 0) ~= (b.lvl or 0) then
    return (a.lvl or 0) > (b.lvl or 0)
  end
  return (a.mana or 0) > (b.mana or 0)
end

local function sight(a, b)
  local ok, res = pcall(g_map.isSightClear, a, b)
  return not ok or res ~= false
end

-- dalga/isin: hedef duz hizada mi (yan sapma <= 1), hangi yone donulmeli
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

local function act(e, t, target, what)
  if e.rune then
    if not B.useRune(e.rune, target) then
      e.have = false
      return false
    end
  else
    B.say(e.w)
  end
  A.status, A.at = what .. ": " .. (e.w or "?"), t
  P.log("Oto " .. A.status, "auto:" .. what, 15000)
  return true
end

P.every("auto", 100, function(t)
  if t - B.lastSay < (cfg.gap or 250) then
    return
  end
  local me = P.me()
  local my = me:getPosition()
  if not my then
    return
  end
  local hp = P.hpPercent(me)
  local heals, healRunes, area, single, line, aRunes, sRunes, haste, recov = {}, {}, {}, {}, {}, {}, {}, {}, {}
  local why = {} -- en guclu haste / saldiri buyusu neden hazir degil
  for _, e in pairs(B.book) do
    local ok, reason = ready(e, t)
    local w0 = e.w or ""
    if not ok and not e.rune then
      local kind = (w0:find("^utani") and w0:find("hur")) and "haste"
        or (e.grp == 1 and not B.notAttack(w0) and not w0:find('"')) and "saldiri"
        or nil
      if kind and (not why[kind] or (e.lvl or 0) < (why[kind].lvl or 0)) then
        why[kind] = { lvl = e.lvl, text = w0 .. ": " .. reason }
      end
    end
    if ok then
      local w = e.w or ""
      if e.rune then
        if e.kind == "heal" or e.grp == 2 then
          table.insert(healRunes, e)
        elseif e.kind == "alan" then
          table.insert(aRunes, e)
        else
          table.insert(sRunes, e)
        end
      elseif isSelfHeal(e) then
        table.insert(heals, e)
      elseif e.grp == 1 and not w:find('"') and not B.notAttack(w) then
        if e.kind == "alan" then
          table.insert(area, e)
        elseif e.kind == "yon" then
          table.insert(line, e)
        else
          table.insert(single, e)
        end
      elseif w:find("^utani") and w:find("hur") then
        table.insert(haste, e)
      elseif w:find("^utura") then
        table.insert(recov, e)
      end
    end
  end

  -- 1) kendi cani
  if hp < (cfg.healRuneHp or 35) and healRunes[1] and act(healRunes[1], t, me, "heal") then
    return
  end
  if hp < (cfg.healHigh or 80) and #heals > 0 then
    table.sort(heals, byPower)
    local e = hp < (cfg.healLow or 50) and heals[1] or heals[#heals]
    act(e, t, me, "heal")
    return
  end

  -- 2) saldiri
  local ctl = P.ctl()
  local att = g_game.getAttackingCreature()
  local tp = att and not att:isDead() and att:getPosition() or nil
  if ctl.attack ~= false and not isInPz() then
    if tp and tp.z ~= my.z then
      tp = nil
    end
    if #area > 0 and P.countMonsters(cfg.areaRange or 3) >= (cfg.areaMin or 3) then
      table.sort(area, byPower)
      act(area[1], t, nil, "alan")
      return
    end
    if tp then
      local d = P.dist(my, tp)
      local clear = sight(my, tp)
      if
        #aRunes > 0
        and d <= (cfg.runeRange or 7)
        and clear
        and P.countMonsters(cfg.runeArea or 2, tp) >= (cfg.areaMin or 3)
      then
        act(aRunes[1], t, att, "alan rune")
        return
      end
      table.sort(single, byPower)
      for _, e in ipairs(single) do
        if d <= (e.range or cfg.singleRange or 4) and clear then
          act(e, t, att, "tek")
          return
        end
      end
      local ld = lineDir(my, tp)
      if #line > 0 and ld and d <= 5 then
        table.sort(line, byPower)
        if me:getDirection() ~= ld then
          g_game.turn(ld)
        end
        act(line[1], t, att, "yon")
        return
      end
      if #sRunes > 0 and d <= (cfg.runeRange or 7) and clear then
        act(sRunes[1], t, att, "rune")
        return
      end
    end
  end

  -- 3) haste / recovery
  local hasted = false
  if hasHaste then
    local ok, res = pcall(hasHaste)
    hasted = ok and res == true
  end
  if #haste > 0 and not hasted then
    table.sort(haste, byPower)
    act(haste[1], t, me, "haste")
    return
  end
  if #recov > 0 and (tp or P.countMonsters(5) > 0) then
    table.sort(recov, byPower)
    act(recov[1], t, me, "recovery")
    return
  end
  -- teshis (panel): neden bir sey atmiyor
  local n, off = 0, 0
  for _, e in pairs(B.book) do
    n = n + 1
    if not B.usable(e) then
      off = off + 1
    end
  end
  local extra = ""
  if not hasted and why.haste then
    extra = extra .. " | haste " .. why.haste.text
  elseif not hasted and #haste == 0 then
    extra = extra .. " | haste buyusu defterde yok"
  end
  if why.saldiri and #single + #area + #line == 0 then
    extra = extra .. " | " .. why.saldiri.text
  end
  if n == 0 then
    A.idle = "buyu listesi yok (meslek?)"
  elseif ctl.attack == false then
    A.idle = "oto saldiri kapali"
  elseif not tp then
    A.idle = "hedef yok"
  else
    A.idle = string.format("hedef %d kare, hazir buyu yok", P.dist(my, tp))
  end
  -- ayrinti sadece bot konsoluna (panel kisa kalsin)
  P.log(
    string.format(
      "Oto bekliyor: %s (tek %d, alan %d, rune %d, kapali %d)%s",
      A.idle,
      #single,
      #area,
      #sRunes + #aRunes,
      off,
      extra
    ),
    "auto:idle",
    20000
  )
end)

P.on("beforeWrite", function(st)
  st.au = (A.at and P.now() - A.at < 5000) and A.status or (A.idle and ("bekliyor, " .. A.idle)) or nil
end)
