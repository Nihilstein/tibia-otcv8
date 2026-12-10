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
