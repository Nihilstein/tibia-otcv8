-- Oto profil: her karakter kendi kendini surdurur (55_book defteri: meslek listesi + ogrenilenler).
-- Esya sirasi (kendi araligi, buyuyu beklemez): can < healRuneHp heal rune, can < potHp can potu,
--   mana < manaPct mana potu / mana rune (elle bir kez kullandigin esya da ogrenilir).
-- Buyu sirasi (gap ms): kendi heal'i -> utamo vita (shield: mage/druid hep, paladin %30) -> haste ->
--   taunt (exeta, knight) -> saldiri: 1 canavar tek hedef, areaMin+ canavar alan (dalga/isin hizadaysa doner)
--   -> buff (kendine: utito/bless/tempo; takima: "... mas sio" yakinda uye varken) -> recovery (utura).
-- Druid'in takim heal'i (sio / toplu) 50_heal'de. 60_spells kurali olan buff/taunt/haste'i oraya birakir.
-- Lider de yapar (profile.leader = false ile sadece takipciler). Baska oyuncu olsa da atar (kullanici istegi).
local P = Party
if not P.isMember then
  return
end
local cfg = P.cfg.profile or {}
local B = P.Book
if not B or cfg.enabled == false or (P.isLeader and cfg.leader == false) then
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
  if e.rune and e.have ~= true then
    return false, "esya yok"
  end
  return true
end
A.ready = ready

-- 60_spells kurali olan kelimeler: o kategori (buff/taunt/haste) kurallara birakilir
local ruled = {}
do
  local sc = P.cfg.spells or {}
  for _, list in ipairs({ sc.all or {}, sc[P.role] or {} }) do
    for _, r in ipairs(list) do
      if type(r.spell) == "string" then
        ruled[B.norm(r.spell)] = true
      end
    end
  end
end
local hasteRuled = false
for w in pairs(ruled) do
  hasteRuled = hasteRuled or (w:find("^utani") ~= nil)
end

local function isSelfHeal(e)
  if e.grp ~= 2 then
    return false
  end
  if e.selfHeal then
    return true
  end
  local w = e.w or ""
  return w:find("^exura") ~= nil and not w:find("sio") and not w:find(" mas")
end

-- defter girdisinin kategorisi (kelimeden / esya turunden)
local function category(e)
  local w = e.w or ""
  if e.rune then
    if e.kind == "potheal" or e.kind == "potmana" then
      return e.kind
    elseif e.kind == "heal" or e.grp == 2 then
      return "healrune"
    elseif e.kind == "alan" then
      return "arune"
    end
    return "srune"
  end
  if w:find('"') then
    return nil
  end
  if w == "utamo vita" then
    return "shield"
  elseif w:find("^utani") and w:find("hur") then
    return "haste"
  elseif w:find("^exeta") then
    return "taunt"
  elseif w:find("mas sio$") then
    return "party"
  elseif w:find("^utito") or w:find("^utamo tempo") or w:find(" bless$") then
    return "buff"
  elseif w:find("^utura") then
    return "recov"
  elseif isSelfHeal(e) then
    return "heal"
  elseif e.grp == 1 and not B.notAttack(w) then
    return (e.kind == "alan" and "area") or (e.kind == "yon" and "line") or "single"
  end
  return nil
end
A.category = category

local function byPower(a, b)
  if (a.pow or 0) ~= (b.pow or 0) then
    return (a.pow or 0) > (b.pow or 0)
  end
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

local function state(fn)
  if type(fn) ~= "function" then
    return nil
  end
  local ok, res = pcall(fn)
  return ok and res == true
end

-- haste/kalkan: atildiktan sonra durum gelmediyse (3 kez) bu buyu calismiyor -> retryMin kapali
local verify = nil
local function act(e, t, target, what, check)
  if e.rune then
    if not B.useRune(e.rune, target) then
      e.have = false
      return false
    end
  else
    B.say(e.w)
  end
  if check then
    verify = { e = e, at = t, fn = check }
  end
  A.status, A.at = what .. ": " .. (e.w or "?"), t
  P.log("Oto " .. A.status, "auto:" .. what, 15000)
  return true
end

local function best(list)
  table.sort(list, byPower)
  return list[1]
end

-- yakinda (7 kare) online parti uyesi var mi (parti buff'i icin)
local function mateNear(my)
  for _, m in ipairs(P.members) do
    if m.key ~= P.myKey then
      local c = P.creatureOf(m.key)
      local cp = c and not c:isDead() and c:getPosition()
      if cp and cp.z == my.z and P.dist(cp, my) <= 7 then
        return true
      end
    end
  end
  return false
end

P.every("auto", 100, function(t)
  local me = P.me()
  local my = me:getPosition()
  if not my then
    return
  end
  local hp, mp = P.hpPercent(me), P.manaPercent()
  local role = B.myRole() or P.role

  -- haste/kalkan dogrulama
  if verify and t - verify.at > 1200 then
    local e = verify.e
    if state(verify.fn) == false then
      e.stateMiss = (e.stateMiss or 0) + 1
      if e.stateMiss >= 3 then
        e.off, e.offAt, e.stateMiss = "durum", os.time(), 0
        P.log("Oto: " .. (e.w or "?") .. " etki etmiyor, " .. (cfg.retryMin or 30) .. " dk sonra yeniden", "auto:off")
      end
    else
      e.stateMiss = 0
    end
    verify = nil
  end

  local L = {}
  local C = {} -- kategori -> { e, ready, own (kendi beklemesinden kalan ms) }: hazir + sadece beklemede olanlar
  local why = {} -- kategori -> en dusuk seviyeli hazir olmayanin sebebi (konsol teshisi)
  for _, e in pairs(B.book) do
    local cat = category(e)
    if cat then
      local ok, reason = ready(e, t)
      if ok or reason == "bekleme" or reason == "grup bekleme" then
        C[cat] = C[cat] or {}
        local own = (e._last or -1e9) + (e.cd or DEF_CD[e.grp or 0] or 2000) - t
        table.insert(C[cat], { e = e, ready = ok == true, own = math.max(0, own) })
      end
      if ok then
        L[cat] = L[cat] or {}
        table.insert(L[cat], e)
      elseif not e.rune and (not why[cat] or (e.lvl or 0) < (why[cat].lvl or 0)) then
        why[cat] = { lvl = e.lvl, text = (e.w or "?") .. ": " .. reason }
      end
    end
  end
  local function has(cat)
    return L[cat] ~= nil and #L[cat] > 0
  end
  local ctl = P.ctl()
  local pz = isInPz()
  local att = g_game.getAttackingCreature()
  local tp = att and not att:isDead() and att:getPosition() or nil
  if tp and tp.z ~= my.z then
    tp = nil
  end
  local near = P.countMonsters(cfg.areaRange or 3)
  local fight = tp ~= nil or P.countMonsters(5) > 0

  -- 1) esya (kendi araligi)
  if t - (A.itemAt or -1e9) >= (cfg.itemGap or 1000) then
    local e, what
    if hp < (cfg.healRuneHp or 40) and has("healrune") then
      e, what = best(L.healrune), "heal rune"
    elseif hp < (cfg.potHp or 50) and has("potheal") then
      e, what = best(L.potheal), "can potu"
    elseif mp < (cfg.manaPct or 50) and has("potmana") then
      e, what = best(L.potmana), "mana"
    end
    if e and act(e, t, me, what) then
      A.itemAt = t
      return
    end
  end

  if t - B.lastSay < (cfg.gap or 250) then
    return
  end

  -- 2) kendi cani
  if hp < (cfg.healHigh or 80) and has("heal") then
    table.sort(L.heal, byPower)
    act(hp < (cfg.healLow or 50) and L.heal[1] or L.heal[#L.heal], t, me, "heal")
    return
  end

  -- 3) magic shield
  local shieldHp = (cfg.shield or {})[role or ""]
  if shieldHp and hp < shieldHp and has("shield") and state(hasManaShield) ~= true then
    act(best(L.shield), t, me, "shield", hasManaShield)
    return
  end

  -- 4) haste
  local hasted = state(hasHaste) == true
  if not hasted and not hasteRuled and has("haste") then
    act(best(L.haste), t, me, "haste", hasHaste)
    return
  end

  -- 5) taunt (knight): yanimda canavar
  if ctl.exeta ~= false and not pz and has("taunt") and P.countMonsters(cfg.tauntRange or 2) > 0 then
    local list = {}
    for _, e in ipairs(L.taunt) do
      if not ruled[e.w] then
        table.insert(list, e)
      end
    end
    if #list > 0 then
      act(best(list), t, nil, "taunt")
      return
    end
  end

  local waiting = nil -- en guclu saldiri buyusu bekleniyor (teshis)
  -- 6) saldiri: 1 canavar -> en guclu tek hedef; 2+ canavar -> en guclu alan (kullanici istegi).
  -- "En guclu": seviyesi en yuksek (esitse guc/mana). Hazir degilse dusuk seviyeye gecmez, bekler;
  -- sadece kendi beklemesi uzunsa (> waitBestMs, "exhausted"tan ogrenilir) siradakini atar.
  -- Dalga/isin (exevo * hur/lux) varsayilan kapali (profile.waves = true ile acilir).
  if ctl.attack ~= false and not pz then
    local d = tp and P.dist(my, tp) or 99
    local clear = tp ~= nil and sight(my, tp)
    local min = cfg.areaMin or 2
    local waitMs = cfg.waitBestMs or 2500
    -- en guclu uygun buyu; nil, true = en gucluyu bekle
    local function pickBest(cat, fits)
      local list = C[cat]
      if not list then
        return nil, false
      end
      table.sort(list, function(a, b)
        return byPower(a.e, b.e)
      end)
      for i, x in ipairs(list) do
        if fits(x.e) then
          if x.ready then
            return x.e, false
          end
          -- ayni seviye (ayni kademe) hazir olan varsa o
          for j = i + 1, #list do
            local y = list[j]
            if (y.e.pow or 0) ~= (x.e.pow or 0) or (y.e.lvl or 0) < (x.e.lvl or 0) then
              break
            end
            if y.ready and fits(y.e) then
              return y.e, false
            end
          end
          if x.own <= waitMs then
            return nil, true
          end
        end
      end
      return nil, false
    end
    local function tryLine()
      local ld = tp and lineDir(my, tp)
      if cfg.waves and has("line") and ld and d <= 5 then
        if me:getDirection() ~= ld then
          g_game.turn(ld)
        end
        return act(best(L.line), t, att, "dalga")
      end
      return false
    end
    local function tryAreaRune()
      return has("arune")
        and clear
        and d <= (cfg.runeRange or 7)
        and P.countMonsters(cfg.runeArea or 2, tp) >= min
        and act(best(L.arune), t, att, "alan rune")
    end
    local function trySingleRune()
      return has("srune") and clear and d <= (cfg.runeRange or 7) and act(best(L.srune), t, att, "rune")
    end
    -- alan: buyunun kendi yaricapinda (UE 5, exori 1, bilinmeyen areaRange) min+ canavar
    -- (takipci formasyonda liderin 3-5 kare arkasinda: sabit 3 karelik sayim UE'yi atmiyordu)
    -- true: atti ya da en gucluyu bekliyor (buff'lar yine de atilabilir)
    local function attack()
      local ae, aWait = pickBest("area", function(e)
        return P.countMonsters(e.radius or cfg.areaRange or 3) >= min
      end)
      if ae then
        return act(ae, t, nil, "alan")
      end
      if aWait then
        return false, "en guclu alan buyusu bekleniyor"
      end
      local cluster = tp and P.countMonsters(cfg.runeArea or 2, tp) or 0
      if (near >= min or cluster >= min) and (tryAreaRune() or tryLine()) then
        return true
      end
      if not tp then
        return false
      end
      local se, sWait = pickBest("single", function(e)
        return clear and d <= (e.range or cfg.singleRange or 4)
      end)
      if se then
        return act(se, t, att, "tek")
      end
      if sWait then
        return false, "en guclu tek hedef buyusu bekleniyor"
      end
      return trySingleRune() or tryLine()
    end
    local acted
    acted, waiting = attack()
    if acted then
      return
    end
  end

  -- 7) buff (savasta)
  if fight and not pz then
    local list = {}
    for _, e in ipairs(L.buff or {}) do
      local w = e.w
      local mode = true
      if w == "utito tempo" then
        mode = hp >= 60 -- saldiri modu: can iyiyken
      elseif w:find("^utamo tempo") then
        mode = hp < 60 -- savunma modu: can dusukken
      end
      if not ruled[w] and mode and t - (e._last or -1e9) >= math.max(e.cd or 0, cfg.buffSelfMs or 10000) then
        table.insert(list, e)
      end
    end
    if #list > 0 then
      act(best(list), t, me, "buff")
      return
    end
    if has("party") and mateNear(my) then
      for _, e in ipairs(L.party) do
        if not ruled[e.w] and t - (e._last or -1e9) >= math.max(e.cd or 0, cfg.buffPartyMs or 120000) then
          act(e, t, me, "takim buff")
          return
        end
      end
    end
    if has("recov") then
      act(best(L.recov), t, me, "recovery")
      return
    end
  end

  -- teshis: panel kisa, ayrinti konsolda
  local n = 0
  for _ in pairs(B.book) do
    n = n + 1
  end
  local extra = ""
  if not hasted and why.haste then
    extra = extra .. " | haste " .. why.haste.text
  elseif not hasted and not has("haste") and not hasteRuled then
    extra = extra .. " | haste buyusu yok"
  end
  for _, k in ipairs({ "single", "area" }) do
    if why[k] and not has(k) then
      extra = extra .. " | " .. why[k].text
    end
  end
  if n == 0 then
    A.idle = "buyu listesi yok (meslek?)"
  elseif waiting then
    A.idle = waiting
  elseif pz then
    A.idle = "koruma alani (PZ)"
  elseif ctl.attack == false then
    A.idle = "oto saldiri kapali"
  elseif not tp and near == 0 then
    A.idle = "hedef yok"
  else
    A.idle = string.format("hedef %s, hazir buyu yok", tp and (P.dist(my, tp) .. " kare") or "-")
  end
  P.log("Oto bekliyor: " .. A.idle .. extra, "auto:idle", 20000)
end)

P.on("beforeWrite", function(st)
  st.au = (A.at and P.now() - A.at < 5000) and A.status or (A.idle and ("bekliyor, " .. A.idle)) or nil
end)
