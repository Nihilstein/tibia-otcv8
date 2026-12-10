-- Oyun ekraninda lider kontrol ikonlari (addIcon: game_bot/functions/icon.lua).
-- Varsayilan yer: harita alaninin alt kenari, ortada. Ctrl + surukle ile tasinir (yer kaydedilir).
-- Kapatmak: config > ui.icons = false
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
      return "MOD\n" .. c.mode:upper()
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
  { "targetSync", "HEDEF", HK.targetSync },
  { "buffs", "BUFF", HK.buffs },
  { "exeta", "EXETA" },
  { "heal", "HEAL" },
  { "npcSync", "NPC" },
  { "pickup", "LOOT" },
  { "roam", "GEZ" },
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

-- icon.lua ilk yeri storage._icons[id]'de saklar, sonraki varsayilanlari yok sayar: ikon seti ya da
-- boyutu degisince (yeni surumde ikon eklendi) kayitli yerleri sil -> yeni dizilim. Ayni sette
-- kullanicinin Ctrl+surukle ile tasidigi yerler korunur.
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
local step = 0.06 * size / 50 -- ikonlar arasi (harita genisligi orani)
for i, d in ipairs(defs) do
  -- alt kenar boyunca ortalanmis sira (0..1 harita panelinin orani)
  local x = 0.5 + (i - (n + 1) / 2) * step
  local w = addIcon("party_" .. d.id, { text = d.id, switchable = false, x = x, y = 0.97 }, function()
    d.click()
    refresh()
  end)
  if w then
    w:setBackgroundColor("#000000aa") -- harita ustunde okunur olsun
    -- kucult: boyut degisince icon.lua:150 onGeometryChange yerini yeniden hesaplar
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
