-- Target sync: whatever the target caller (default: leader) attacks, the others attack too.
-- Matched by creature ID (same on all clients). Followers use chase=stand (so following isn't broken).
local P = Party
local cfg = P.cfg.target
if not P.isMember then
  return
end

local lastAttack, lastBotCheck = 0, 0

P.every("target", cfg.interval, function(t)
  -- caller: publish its target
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

  -- on followers CaveBot / TargetBot break following with their own movement
  if not P.isLeader and t - lastBotCheck > 3000 then
    lastBotCheck = t
    if cfg.disableCaveBotOnFollowers and P.botOn(CaveBot) then
      pcall(CaveBot.setOff)
      P.log("Follower: CaveBot turned off (conflicts with following)")
    end
    if cfg.disableTargetBotOnFollowers and P.botOn(TargetBot) then
      pcall(TargetBot.setOff)
      P.log("Follower: TargetBot turned off (target sync active)")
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
