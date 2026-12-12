-- At game start: open the backpack (and the bags inside it), note the item ids (55_book seenItems),
-- look at unknown runes/potions (56_identify), then close what was opened. Seen items are later used like
-- a hotkey even with the bag closed (g_game.useInventoryItemWith). Bags that are already open are left alone.
local P = Party
local B = P.Book
local cfg = P.cfg.profile
if not B or cfg.openBags == false then
  return
end
local I = P.Identify
local S = { phase = "wait" }
P.Bags = S

local function call(obj, name, arg)
  local ok, res = pcall(function()
    return obj[name](obj, arg)
  end)
  return ok and res or nil
end

local function containers()
  local ok, res = pcall(g_game.getContainers)
  return ok and type(res) == "table" and res or {}
end

local function noteSeen()
  for _, c in pairs(containers()) do
    for _, item in ipairs(call(c, "getItems") or {}) do
      local id = call(item, "getId")
      if id then
        B.seenItems[tostring(id)] = true
      end
    end
  end
  B.runeScanAt = nil -- book scan right away
end

P.every("bags", 300, function(t)
  if S.phase == "done" then
    return
  end
  local me = P.me()
  S.at = S.at or t
  if S.phase == "wait" then
    if t - S.at < (cfg.bagDelayMs or 3000) then
      return
    end
    S.before = {}
    local backOpen = false
    local back = call(me, "getInventoryItem", InventorySlotBack)
    local backId = back and call(back, "getId")
    for id, c in pairs(containers()) do
      S.before[id] = true
      local ci = call(c, "getContainerItem")
      if ci and backId and call(ci, "getId") == backId then
        backOpen = true
      end
    end
    if not back then
      S.phase = "done"
      return
    end
    if not backOpen then
      pcall(g_game.open, back)
    end
    S.phase, S.at = "subs", t
  elseif S.phase == "subs" then
    if t - S.at < 1000 then
      return
    end
    -- sub-bags in the newly opened bag (at most 6), each in a new window
    local n = 0
    for id, c in pairs(containers()) do
      if not S.before[id] then
        for _, item in ipairs(call(c, "getItems") or {}) do
          if n < (cfg.bagMax or 6) and call(item, "isContainer") then
            n = n + 1
            pcall(g_game.open, item)
          end
        end
      end
    end
    S.phase, S.at = "seen", t
  elseif S.phase == "seen" then
    if t - S.at < 1200 then
      return
    end
    noteSeen()
    if I then
      I.fast = true
    end
    S.phase, S.at = "look", t
  elseif S.phase == "look" then
    if I and I.hasUnknown() and t - S.at < (cfg.bagLookMs or 25000) then
      return
    end
    noteSeen()
    if I then
      I.fast = false
    end
    for id, c in pairs(containers()) do
      if not S.before[id] then
        pcall(g_game.close, c)
      end
    end
    S.phase = "done"
    P.log("Bags scanned: items remembered, usable even with the bag closed", "bags", 0)
  end
end)
