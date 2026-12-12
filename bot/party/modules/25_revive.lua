-- Olum: takipci (ve lider) olunce olum penceresini kapatip ayni karakterle yeniden girer
-- (istemcinin "Ok" dugmesiyle ayni: game_playerdeath.lua okFunc -> CharacterList.doLogin).
-- Girince bot yeniden yuklenir: parti daveti 20_party ile, lidere donus 30_follow ile
-- (uzak/baska kat: liderin gecis kayitlari + LocalPlayer:autoWalk uzun yol).
-- DOGRULANMADI: Eldervale'de olumde baglanti acik kalip pencere mi cikiyor, yoksa dogrudan
-- karakter listesine mi atiyor (o durumda istemcinin autoReconnect ayari girer).
local P = Party
local C = P.cfg.party
if not P.isMember or C.autoRelog == false then
  return
end
local Rv = { deadAt = nil, tryAt = -1e9 }
P.Revive = Rv

-- 8.6: sunucu olumde baglantiyi keser -> onGameEnd -> bot temizlenir (game_bot offline/clear): bu modulun
-- macro'su olumden sonra HIC calismaz. Olum paketi gelir gelmez (can 0, baglanti kopmadan once) istemcinin
-- global zamanlayicisina (modules.game_bot ortami -> _G.scheduleEvent) yeniden girisi kur: bot dursa da calisir.
local function relog(m, game)
  local lp = game and game.isOnline() and game.getLocalPlayer()
  if lp and lp:getHealth() > 0 then
    return -- bu arada dirildi / zaten girdi
  end
  if m.game_playerdeath and m.game_playerdeath.reset then
    pcall(m.game_playerdeath.reset)
  end
  local ce = m.client_entergame
  if ce and ce.CharacterList and ce.CharacterList.doLogin then
    pcall(ce.CharacterList.doLogin)
  end
end

local function armGlobal()
  if Rv.armed then
    return
  end
  local m = type(modules) == "table" and modules or {}
  local ok, sched = pcall(function()
    return m.game_bot and m.game_bot.scheduleEvent
  end)
  if not ok or type(sched) ~= "function" then
    return
  end
  Rv.armed = true
  Rv.tryAt = P.now() -- macro yedegi ayni anda ikinci kez denemesin
  local game = g_game
  pcall(sched, function()
    relog(m, game)
  end, C.reviveMs or 3000)
  P.log("Oldum: " .. math.floor((C.reviveMs or 3000) / 1000) .. " sn sonra yeniden giris", "revive", 0)
end

P.on("creatureHp", function(c, hp)
  if hp and hp <= 0 then
    local ok, mine = pcall(function()
      return c:getId() == P.me():getId()
    end)
    if ok and mine then
      armGlobal()
    end
  end
end)

P.every("revive", 500, function(t)
  local me = P.me()
  local dead = me:getHealth() <= 0
  if not dead then
    Rv.deadAt = nil
    return
  end
  Rv.deadAt = Rv.deadAt or t
  if t - Rv.deadAt < (C.reviveMs or 3000) or t - Rv.tryAt < 15000 then
    return
  end
  Rv.tryAt = t
  P.log("Oldum: yeniden giris yapiliyor", "revive", 0)
  local m = type(modules) == "table" and modules or {}
  if m.game_playerdeath and m.game_playerdeath.reset then
    pcall(m.game_playerdeath.reset)
  end
  local ce = m.client_entergame
  if ce and ce.CharacterList and ce.CharacterList.doLogin then
    pcall(ce.CharacterList.doLogin)
  end
  if P.Follow then
    P.Follow.done = {} -- eski gecisler yeniden kullanilabilsin (tapinaktan donus)
  end
end)
