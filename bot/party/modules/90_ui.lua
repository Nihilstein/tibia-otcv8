-- Panel: durum, lider kontrolleri, kisayollar, config duzenleyici
local P = Party
local HK = P.cfg.hotkeys

UI.Separator()
local status = UI.Label("Party: yukleniyor")
status:setTextAlign(5) -- AlignTopLeft (sandbox sabiti yok)
status:setTextWrap(true)

local function onoff(v)
  return v and "ON" or "OFF"
end

-- Lider kontrolleri
local buttons = {}
local function refreshButtons()
  if not P.isLeader then
    return
  end
  local c = P.store.ctl
  buttons.mode:setText("Mod: " .. c.mode:upper() .. " [" .. HK.mode .. "]")
  buttons.target:setText("Hedef senk: " .. onoff(c.targetSync) .. " [" .. HK.targetSync .. "]")
  buttons.buffs:setText("Bufflar: " .. onoff(c.buffs) .. " [" .. HK.buffs .. "]")
  buttons.exeta:setText("Exeta: " .. onoff(c.exeta))
  buttons.heal:setText("Heal: " .. onoff(c.heal))
  buttons.npc:setText("NPC senk: " .. onoff(c.npcSync))
  buttons.pickup:setText("Box/Orb toplama: " .. onoff(c.pickup))
  buttons.roam:setText("Gezgin (oto farm): " .. onoff(c.roam))
  buttons.attack:setText("Oto saldiri (buyu+rune): " .. onoff(c.attack ~= false))
end

if P.isLeader then
  local cycle = { auto = "stack", stack = "line", line = "auto" }
  local prevMode = nil
  local function setMode(m)
    P.setCtl("mode", m)
    refreshButtons()
  end
  local function cycleMode()
    local cur = P.store.ctl.mode
    setMode(cycle[cur] or "auto")
  end
  local function toggleMode(m)
    if P.store.ctl.mode == m then
      setMode(prevMode or "auto")
    else
      prevMode = (cycle[P.store.ctl.mode] and P.store.ctl.mode) or prevMode
      setMode(m)
    end
  end
  local function toggleFlag(k)
    P.setCtl(k, not P.store.ctl[k])
    refreshButtons()
  end
  -- ekran ikonlari (92_icons) ayni fonksiyonlari kullanir
  P.Ctl = { cycleMode = cycleMode, toggleMode = toggleMode, toggleFlag = toggleFlag }
  P.on("ctl", refreshButtons)

  UI.Label("Lider kontrolleri:")
  buttons.mode = UI.Button("Mod", cycleMode)
  UI.Button("SPREAD [" .. HK.spread .. "]", function()
    toggleMode("spread")
  end)
  UI.Button("CHAIN [" .. HK.chain .. "]", function()
    toggleMode("chain")
  end)
  UI.Button("STOP [" .. HK.stop .. "]", function()
    toggleMode("stop")
  end)
  buttons.target = UI.Button("Hedef", function()
    toggleFlag("targetSync")
  end)
  buttons.buffs = UI.Button("Buff", function()
    toggleFlag("buffs")
  end)
  buttons.exeta = UI.Button("Exeta", function()
    toggleFlag("exeta")
  end)
  buttons.heal = UI.Button("Heal", function()
    toggleFlag("heal")
  end)
  buttons.npc = UI.Button("NPC", function()
    toggleFlag("npcSync")
  end)
  buttons.pickup = UI.Button("Box/Orb", function()
    toggleFlag("pickup")
  end)
  buttons.roam = UI.Button("Gezgin", function()
    toggleFlag("roam")
  end)
  buttons.attack = UI.Button("Oto saldiri", function()
    P.setCtl("attack", P.store.ctl.attack == false)
    refreshButtons()
  end)
  refreshButtons()

  hotkey(HK.mode, cycleMode)
  hotkey(HK.spread, function()
    toggleMode("spread")
  end)
  hotkey(HK.chain, function()
    toggleMode("chain")
  end)
  hotkey(HK.stop, function()
    toggleMode("stop")
  end)
  hotkey(HK.buffs, function()
    toggleFlag("buffs")
  end)
  hotkey(HK.targetSync, function()
    toggleFlag("targetSync")
  end)
end

UI.Button("Config duzenle", function()
  -- tum ayarlar (dosyada olmayanlar varsayilandan doldurulmus; karakter ozel ezme haric)
  local text = json.encode(P.baseCfg or P.DEFAULT_CONFIG, 2)
  UI.MultilineEditorWindow(
    text,
    { title = "party/config.json (kaydet -> 4 client otomatik yenilenir)" },
    function(newText)
      local ok, res = pcall(function()
        return json.decode(newText)
      end)
      if not ok or type(res) ~= "table" then
        return P.warn("JSON hatasi, kaydedilmedi: " .. tostring(res), "cfgerr", 0)
      end
      g_resources.writeFileContents(P.configPath, newText)
      P.log("Config kaydedildi, 2 sn icinde tum clientlar yenilenir.", "cfgok", 0)
    end
  )
end)
if P.Book then
  UI.Button("Buyu defterim (konsola yaz)", function()
    P.Book.dump()
  end)
  UI.Button("Buyu defteri sifirla + !spells", function()
    P.Book.reset()
    P.log("Buyu defteri sifirlandi, liste yeniden istenecek.", "bookreset", 0)
  end)
end
UI.Separator()

-- Durum yazisi
P.every("ui", 400, function(t)
  local ctl = P.ctl()
  local lines = {}
  table.insert(
    lines,
    "Party v" .. P.version .. " | " .. P.myName .. " (" .. tostring(P.role) .. (P.isLeader and ", LIDER" or "") .. ")"
  )
  table.insert(
    lines,
    "Senk: "
      .. (P.Sync and P.Sync.transport or "-")
      .. " | Mod: "
      .. tostring(ctl.mode):upper()
      .. (P.Follow and not P.isLeader and (" | " .. P.Follow.status) or "")
  )
  if P.Roam and P.store.ctl.roam then
    table.insert(lines, "Gezgin: " .. tostring(P.Roam.status))
  end
  local lt = P.state.tr and P.state.tr[1]
  if lt and lt.from and lt.to then
    table.insert(
      lines,
      string.format(
        "Son gecisim: %s %d,%d,%d > %d,%d,%d",
        tostring(lt.kind or "?"),
        lt.from.x,
        lt.from.y,
        lt.from.z,
        lt.to.x,
        lt.to.y,
        lt.to.z
      )
    )
  end
  for _, m in ipairs(P.members) do
    if m.key ~= P.myKey then
      local p = P.peers[m.key]
      if P.peerOnline(m.key) and p.s then
        local s = p.s
        table.insert(
          lines,
          string.format("%s %s HP%d MP%d %s", m.name, m.role:sub(1, 3), s.hp or 0, s.mp or 0, s.fs or "")
        )
        if type(s.npcr) == "string" then
          table.insert(lines, "  NPC> " .. s.npcr)
        end
        if type(s.bk) == "string" then
          table.insert(lines, "  Buyu: " .. s.bk .. (type(s.au) == "string" and (" | " .. s.au) or ""))
        end
      else
        table.insert(lines, m.name .. " " .. m.role:sub(1, 3) .. " -- offline")
      end
    end
  end
  status:setText(table.concat(lines, "\n"))
end)
