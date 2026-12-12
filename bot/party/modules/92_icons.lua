-- Leader control icons on the game screen (addIcon: game_bot/functions/icon.lua).
-- Default position: bottom edge of the map area, centered. Move with Ctrl + drag (position is saved).
-- To disable: config > ui.icons = false
local P = Party
if not P.isLeader or not P.Ctl or not (P.cfg.ui and P.cfg.ui.icons) then
  return
end
local C, HK = P.Ctl, P.cfg.hotkeys

local GREEN, RED, WHITE = "#00ff00", "#ff4040", "#ffffff"
local defs = {
  {
    id = "mode",
    text = function(c)
      return "MODE\n" .. c.mode:upper()
    end,
    color = function(_)
      return WHITE
    end,
    click = C.cycleMode,
    key = HK.mode,
  },
  {
    id = "spread",
    text = function(_)
      return "SPREAD"
    end,
    color = function(c)
      return c.mode == "spread" and GREEN or RED
    end,
    click = function()
      C.toggleMode("spread")
    end,
    key = HK.spread,
  },
  {
    id = "chain",
    text = function(_)
      return "CHAIN"
    end,
    color = function(c)
      return c.mode == "chain" and GREEN or RED
    end,
    click = function()
      C.toggleMode("chain")
    end,
    key = HK.chain,
  },
  {
    id = "stop",
    text = function(_)
      return "STOP"
    end,
    color = function(c)
      return c.mode == "stop" and GREEN or RED
    end,
    click = function()
      C.toggleMode("stop")
    end,
    key = HK.stop,
  },
}
for _, f in ipairs({
  { "targetSync", "TARGET", HK.targetSync },
  { "buffs", "BUFF", HK.buffs },
  { "exeta", "EXETA" },
  { "heal", "HEAL" },
  { "npcSync", "NPC" },
  { "pickup", "LOOT" },
  { "roam", "ROAM" },
}) do
  table.insert(defs, {
    id = f[1],
    text = function(_)
      return f[2]
    end,
    color = function(c)
      return c[f[1]] and GREEN or RED
    end,
    click = function()
      C.toggleFlag(f[1])
    end,
    key = f[3],
  })
end

table.insert(defs, {
  id = "attack",
  text = function(_)
    return "ATTACK"
  end,
  color = function(c)
    return c.attack ~= false and GREEN or RED
  end,
  click = C.toggleAttack,
})

---@type table<string, any>
local icons = {}
P.icons = icons
local function refresh()
  local c = P.store.ctl
  for _, d in ipairs(defs) do
    local w = icons[d.id]
    if w then
      w.text:setText(d.text(c) .. (d.key and ("\n[" .. d.key .. "]") or ""))
      w.text:setColor(d.color(c))
    end
  end
end

local n = #defs
local size = math.max(24, math.min(50, tonumber(P.cfg.ui.iconSize) or 38))

-- icon.lua stores the first position in storage._icons[id] and ignores later defaults: when the icon set or
-- size changes (icons added in a new version) delete the saved positions -> new layout. With the same set,
-- positions the user moved with Ctrl+drag are kept.
local ids = {}
for _, d in ipairs(defs) do
  table.insert(ids, d.id)
end
local layout = table.concat(ids, ",") .. "@" .. size
if storage.partyIconLayout ~= layout then
  if type(storage._icons) == "table" then
    for _, d in ipairs(defs) do
      storage._icons["party_" .. d.id] = nil
    end
  end
  storage.partyIconLayout = layout
end
local step = 0.06 * size / 50 -- spacing between icons (fraction of map width)
for i, d in ipairs(defs) do
  -- row centered along the bottom edge (0..1 fraction of the map panel)
  local x = 0.5 + (i - (n + 1) / 2) * step
  local w = addIcon("party_" .. d.id, { text = d.id, switchable = false, x = x, y = 0.97 }, function()
    d.click()
    refresh()
  end)
  if w then
    w:setBackgroundColor("#000000aa") -- readable over the map
    -- shrink: on size change icon.lua:150 onGeometryChange recomputes the position
    w:setWidth(size)
    w:setHeight(size)
    if P.cfg.ui.iconFont and P.cfg.ui.iconFont ~= "" then
      w.text:setFont(P.cfg.ui.iconFont)
    end
    icons[d.id] = w
  end
end
refresh()
P.on("ctl", refresh)
