-- AOL: a character with an empty neck slot (the amulet of loss is used up on death) buys one with the server
-- command "!aol" (Eldervale). Only when the neck is EMPTY: another amulet is left alone (no buying in a loop).
-- If the neck is still empty after maxTries purchases (no money / item went to the backpack) it waits backoffMs.
-- UNVERIFIED: that "!aol" puts the amulet straight on the neck (to test in game).
local P = Party
local cfg = P.cfg.aol or {}
if not P.isMember or cfg.enabled == false then
  return
end

local A = { tries = 0, at = -1e9, since = nil, warned = nil }
P.Aol = A

local function neckEmpty()
  local ok, item = pcall(function()
    return P.me():getInventoryItem(InventorySlotNeck)
  end)
  return ok and item == nil
end

P.every("aol", cfg.checkMs or 1000, function(t)
  if not P.online() then
    A.since = nil
    return
  end
  if not neckEmpty() then
    A.since, A.tries, A.warned, A.at = nil, 0, nil, -1e9
    return
  end
  -- inventory arrives a little after login: the slot must stay empty for a while
  A.since = A.since or t
  if t - A.since < (cfg.settleMs or 3000) then
    return
  end
  local max = cfg.maxTries or 2
  if A.tries >= max then
    if t - A.at < (cfg.backoffMs or 600000) then
      if t - A.at >= (cfg.retryMs or 15000) and not A.warned then
        A.warned = true
        P.log("AOL: still no amulet after buying, waiting 10 min (money? backpack?)", "aol:fail", 0)
      end
      return
    end
    A.tries, A.warned = 0, nil
  elseif t - A.at < (cfg.retryMs or 15000) then
    return
  end
  A.at, A.tries = t, A.tries + 1
  say(cfg.cmd or "!aol")
  P.log("AOL: neck empty, buying (" .. (cfg.cmd or "!aol") .. ")", "aol:buy", 0)
end)
