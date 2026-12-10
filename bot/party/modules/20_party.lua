-- Parti: otomatik davet / katilma / paylasimli exp
local P = Party
local cfg = P.cfg.party
if not P.isMember then
  return
end

-- Kalkan degerleri (gamelib/const.lua)
local SH_NONE, SH_INVITED_ME, SH_LEADER_NOEXP = 0, 1, 4
local MEMBER_SHIELDS = { [3] = true, [5] = true, [7] = true, [9] = true }
local lastShare = 0

P.every("party", cfg.interval, function(t)
  local me = P.me()
  if P.isLeader then
    local anyMember = false
    for _, m in ipairs(P.followers) do
      local c = P.creatureOf(m.key)
      if c then
        local sh = c:getShield()
        if MEMBER_SHIELDS[sh] then
          anyMember = true
        end
        if cfg.autoInvite and sh == SH_NONE then
          g_game.partyInvite(c:getId())
        end
      end
    end
    if cfg.sharedExp and anyMember and me:getShield() == SH_LEADER_NOEXP and t - lastShare > 5000 then
      lastShare = t
      g_game.partyShareExperience(true)
    end
  elseif cfg.autoJoin then
    local lc = P.creatureOf(P.leaderKey)
    if lc and lc:getShield() == SH_INVITED_ME then
      g_game.partyJoin(lc:getId())
    end
  end
end)
