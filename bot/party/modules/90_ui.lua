-- Leader controls: functions + hotkeys (the on-screen icons of 92_icons use the same functions).
-- No panel widgets (user request): the Party tab only shows version/update (updater) and Party setup (95_setup);
-- everything else runs in the background. Status lines go to the client terminal (P.log -> print, Ctrl+T).
local P = Party
local HK = P.cfg.hotkeys

if P.isLeader then
  local cycle = { auto = "stack", stack = "line", line = "auto" }
  local prevMode = nil
  local function setMode(m)
    P.setCtl("mode", m)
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
  end
  -- auto attack is on unless explicitly false
  local function toggleAttack()
    P.setCtl("attack", P.store.ctl.attack == false)
  end
  P.Ctl = { cycleMode = cycleMode, toggleMode = toggleMode, toggleFlag = toggleFlag, toggleAttack = toggleAttack }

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
