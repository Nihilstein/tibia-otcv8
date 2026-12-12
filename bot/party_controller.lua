--[[
  Party Controller 5 (OTCv8 / vBot) - loader
  Install: this file + the "party" folder into the bot config folder (next to vBot_4.8).
  Updates: party/updater.lua (online; "Update" / "Roll back" in the panel).
  Settings: party/config.json (created on first run, edit in game with "Edit config").
  New feature: add NN_name.lua to party/modules/ (loaded alphabetically).
]]

setDefaultTab("Party")

Party = { dir = configDir .. "/party" }

-- updater first: so a fix can be downloaded even if core/modules are broken
local okU, errU = pcall(dofile, "party/updater.lua")
if not okU then
  warn("[Party] updater failed to load: " .. tostring(errU))
end

local okC, errC = pcall(dofile, "party/core.lua")
if not okC then
  Party.ready = false
  warn("[Party] core failed to load: " .. tostring(errC) .. " (use Update to download the fix)")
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
        warn("[Party] module error " .. f .. ": " .. tostring(err))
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
      .. (Party.isLeader and ", LEADER" or "")
      .. ") modules: "
      .. #Party.loaded
  )
end
