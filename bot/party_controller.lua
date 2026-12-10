--[[
  Party Controller 5 (OTCv8 / vBot) - loader
  Kurulum: bu dosya + "party" klasoru, bot config klasorunun icine (vBot_4.8 yanina).
  Guncelleme: party/updater.lua (online; panelde "Guncelle" / "Geri al").
  Ayarlar: party/config.json (ilk calismada olusur, oyun icinden "Config duzenle").
  Yeni ozellik: party/modules/ icine NN_isim.lua ekle (alfabetik yuklenir).
]]

setDefaultTab("Party")

Party = { dir = configDir .. "/party" }

-- once guncelleyici: core/moduller bozuk gelse bile duzeltme indirilebilsin
local okU, errU = pcall(dofile, "party/updater.lua")
if not okU then
  warn("[Party] updater yuklenemedi: " .. tostring(errU))
end

local okC, errC = pcall(dofile, "party/core.lua")
if not okC then
  Party.ready = false
  warn("[Party] core yuklenemedi: " .. tostring(errC) .. " (Guncelle ile duzeltmeyi indir)")
end

if Party.ready then
  local files = g_resources.listDirectoryFiles(Party.dir .. "/modules", false, false)
  table.sort(files)
  for _, f in ipairs(files) do
    if f:sub(-4):lower() == ".lua" then
      local ok, err = pcall(dofile, "party/modules/" .. f)
      if ok then
        table.insert(Party.loaded, f)
      else
        warn("[Party] modul hatasi " .. f .. ": " .. tostring(err))
      end
    end
  end
  Party.emit("loaded")
  info(
    "[Party] v"
      .. Party.version
      .. " "
      .. Party.myName
      .. " ("
      .. tostring(Party.role)
      .. (Party.isLeader and ", LIDER" or "")
      .. ") moduller: "
      .. #Party.loaded
  )
end
