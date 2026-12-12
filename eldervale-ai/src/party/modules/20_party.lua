-- Party: auto invite / join / shared exp
local P = Party
local cfg = P.cfg.party
if not P.isMember then
  return
end

-- Shield values (gamelib/const.lua)
local SH_NONE, SH_INVITED_ME, SH_LEADER_NOEXP = 0, 1, 4
local MEMBER_SHIELDS = { [3] = true, [5] = true, [7] = true, [9] = true }
local LEADER_SHIELDS = { [4] = true, [6] = true, [8] = true, [10] = true }
local lastShare = 0
local invites = {}
local wrongSince, lastLeave = nil, -1e9

-- party led by someone else (e.g. the leader died and leadership passed to a follower): leave it, the configured
-- leader invites again. Leader: I am only a member. Follower: I became the leader, or the configured leader is in
-- view but not leading my party. Must hold for leaveWrongMs (shield updates arrive one by one).
local function wrongParty(me)
  local mine = me:getShield()
  if P.isLeader then
    return MEMBER_SHIELDS[mine] == true
  end
  if LEADER_SHIELDS[mine] then
    return true
  end
  local lc = P.creatureOf(P.leaderKey)
  return MEMBER_SHIELDS[mine] == true and lc ~= nil and not LEADER_SHIELDS[lc:getShield()]
end

P.every("party", cfg.interval, function(t)
  local me = P.me()
  if cfg.leaveWrong ~= false and wrongParty(me) then
    wrongSince = wrongSince or t
    if t - wrongSince >= (cfg.leaveWrongMs or 3000) and t - lastLeave >= 5000 then
      lastLeave = t
      g_game.partyLeave()
      P.log("Party: led by someone else, leaving (the leader invites again)", "party:leave", 5000)
    end
    return
  end
  wrongSince = nil
  if P.isLeader then
    local anyMember = false
    for _, m in ipairs(P.followers) do
      local c = P.creatureOf(m.key)
      if c then
        local sh = c:getShield()
        if MEMBER_SHIELDS[sh] then
          anyMember = true
        end
        if cfg.autoInvite and sh == SH_NONE and t - (invites[m.key] or -1e9) > 12000 then
          invites[m.key] = t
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
