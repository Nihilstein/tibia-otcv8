-- Hedef senkronu: hedef cagirici (varsayilan lider) neye saldiriyorsa digerleri de ona.
-- Creature ID ile eslesir (tum clientlarda ayni). Takipciler chase=stand (takibi bozmasin).
local P = Party
local cfg = P.cfg.target
if not P.isMember then
  return
end

local lastAttack, lastBotCheck = 0, 0

P.every("target", cfg.interval, function(t)
  -- cagirici: hedefini yayinla
  if P.myKey == P.callerKey then
    local c = g_game.getAttackingCreature()
    P.state.tgt = c and c:getId() or nil
    return
  end
  P.state.tgt = nil
  local ctl = P.ctl()
  if not ctl.targetSync then
    return
  end

  -- takipcide CaveBot / TargetBot kendi hareketiyle takibi bozar
  if not P.isLeader and t - lastBotCheck > 3000 then
    lastBotCheck = t
    if cfg.disableCaveBotOnFollowers and type(CaveBot) == "table" and CaveBot.isOn and CaveBot.isOn() then
      CaveBot.setOff()
      P.log("Takipci: CaveBot kapatildi (takip ile cakisir)")
    end
    if cfg.disableTargetBotOnFollowers and type(TargetBot) == "table" and TargetBot.isOn and TargetBot.isOn() then
      TargetBot.setOff()
      P.log("Takipci: TargetBot kapatildi (hedef senkronu aktif)")
    end
    if cfg.setChaseStand and g_game.getChaseMode() ~= 0 then
      g_game.setChaseMode(0)
    end
  end

  if not P.peerOnline(P.callerKey) then
    return
  end
  local id = P.peers[P.callerKey].s.tgt
  if not id then
    return
  end
  local cur = g_game.getAttackingCreature()
  if cur and cur:getId() == id then
    return
  end
  if t - lastAttack < 400 then
    return
  end
  local c = g_map.getCreatureById(id)
  if not c or c:isRemoved() or c:isDead() or not c:isMonster() then
    return
  end
  local cp, my = c:getPosition(), P.me():getPosition()
  if not cp or cp.z ~= my.z then
    return
  end
  lastAttack = t
  g_game.attack(c)
end)
