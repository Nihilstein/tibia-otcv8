-- Death: when a follower (or the leader) dies, close the death window and log back in with the same character
-- (same as the client's "Ok" button: game_playerdeath.lua okFunc -> CharacterList.doLogin).
-- After login the bot reloads: party invite via 20_party, return to the leader via 30_follow
-- (far/other floor: the leader's transition log + LocalPlayer:autoWalk long path).
-- UNVERIFIED: whether on Eldervale the connection stays open and the window appears on death, or it goes
-- straight to the character list (then the client's autoReconnect setting takes over).
local P = Party
local C = P.cfg.party
if not P.isMember or C.autoRelog == false then
  return
end
local Rv = { deadAt = nil, tryAt = -1e9 }
P.Revive = Rv

-- 8.6: the server drops the connection on death -> onGameEnd -> bot is cleared (game_bot offline/clear): this
-- module's macro NEVER runs after death. As soon as the death packet arrives (hp 0, before the disconnect), schedule
-- the relog on the client's global scheduler (modules.game_bot env -> _G.scheduleEvent): it runs even if the bot stops.
local function relog(m, game)
  local lp = game and game.isOnline() and game.getLocalPlayer()
  if lp and lp:getHealth() > 0 then
    return -- revived meanwhile / already logged in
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
  Rv.tryAt = P.now() -- so the macro fallback doesn't try a second time at once
  local game = g_game
  pcall(sched, function()
    relog(m, game)
  end, C.reviveMs or 3000)
  P.log("Died: relogging in " .. math.floor((C.reviveMs or 3000) / 1000) .. " s", "revive", 0)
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
  P.log("Died: relogging", "revive", 0)
  local m = type(modules) == "table" and modules or {}
  if m.game_playerdeath and m.game_playerdeath.reset then
    pcall(m.game_playerdeath.reset)
  end
  local ce = m.client_entergame
  if ce and ce.CharacterList and ce.CharacterList.doLogin then
    pcall(ce.CharacterList.doLogin)
  end
  if P.Follow then
    P.Follow.done = {} -- old transitions can be reused (returning from the temple)
  end
end)
