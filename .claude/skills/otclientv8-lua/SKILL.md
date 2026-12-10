---
name: otclientv8-lua
description: Writing, reviewing and debugging Lua scripts for OTClientV8 (OTCv8) bot / vBot — macros, hotkeys, callbacks, UI, BotServer sync, CaveBot/TargetBot extensions, multi-client party automation. Use whenever the user asks for a Tibia OTClient / OTCv8 / vBot Lua script, or shares one to fix or extend.
---

# OTClientV8 bot Lua — how scripts actually run

Sources (pinned, `scripts/fetch-refs.sh` -> `.refs/`): `.refs/otclientv8/modules/game_bot/` (executor.lua, functions/*.lua = the bot API),
`.refs/vBot/` (Vithrax vBot 4.8), `.refs/otcv8-dev/src/client/luafunctions_client.cpp` (C++ bindings). Versions: `docs/API_NOTES.md`.
Full method list per class: `reference/cpp-bindings.md`. Exact bot API source (signatures + behavior): `reference/bot-src/*.lua` (executor.lua = sandbox/globals, main.lua = macro/hotkey/schedule/delay, callbacks.lua, player.lua, map.lua, vBot_vlib.lua).
Always run `scripts/check.sh` (StyLua + luacheck + LuaLS with `types/otcv8.lua` + busted) before handing code over. Quick lookup: `scripts/api.sh <regex>`.

## Runtime model (critical — most bugs come from misunderstanding this)
- Language is **Lua 5.1 / LuaJIT**: no `goto`(5.2), no `//`, no `&|~` bit ops (use `bit.band/bor`), no `table.unpack` (use `unpack`), `#` on tables with holes is unreliable.
- Config = folder `/bot/<ConfigName>/` in the client write dir (Windows: `%APPDATA%\OTClientV8\<client>\bot\`). Every `.lua` in it is loaded **alphabetically, recursively**, every `.otui` imported first. vBot uses `_Loader.lua` (underscore sorts first) + `dofile("/vBot/x.lua")` for explicit order.
- All scripts share ONE sandbox `context` table (not `_G`). Top-level `local` = file-private; non-local = shared across config files. Only whitelisted globals exist: `os` only has time/difftime/date/clock; no `io`, `require`, `debug` (except internally). `dofile(path)` is relative to config dir.
- Whole config is destroyed on logout (`offline()` saves storage, clears executor) and re-executed on login/enabling bot/config change/editor save. So every script must be idempotent and rebuild state from `storage` — never assume module-level vars survive.
- Single-threaded. `game_bot/bot.lua:check()` ticks every ~10ms: runs due macros, then due `schedule` entries. No sleep/blocking: a loop waiting for something freezes the client. Use state machines + `delay(ms)`/`schedule(ms, fn)`.
- `macro(timeout, ...)`: minimum effective timeout **50ms** (lower is clamped; "20ms" is impossible). Execution >100ms logs "Slow macro". Errors inside a macro/schedule are pcall'd and logged with file:line — the macro keeps running every tick (error spam). Event callbacks of one type run in ONE loop inside a single pcall (`safeBotCall`): if your `onTalk` throws, every `onTalk` registered after it (other scripts!) is skipped for that event → always pcall your callback bodies.
- `delay(ms)` only blocks the *current* macro/hotkey/callback (`_currentExecution`); calling outside one is an error.
- `now` = `g_clock.millis()` updated each tick. `player` = local player, captured at load (valid until reload).
- `storage` = per-config JSON (`/bot/<cfg>/storage/profile_N.json`), saved on reload/exit. Only JSON-able values (no userdata/functions, avoid sparse numeric keys & mixed tables). Namespace your keys: `storage.myScript = storage.myScript or {...}`.
- Named macros (`macro(100, "Name", fn)`) create a switch; state persisted in `storage._macros[name]` — names must be unique. Unnamed macros are always on.

## Core API cheat-sheet (all globals inside bot)
macro(ms, [name], [hotkey], fn(m), [parent]) → m.isOn/isOff/setOn/setOff/toggle
hotkey(keys, [name], fn) / singlehotkey(keys, name, fn) · onKeyDown/onKeyUp/onKeyPress(fn(keys)) e.g. "F6","Ctrl+1","Escape"
schedule(ms, fn) · delay(ms) · now
Callbacks (return handle with :remove()): onTalk(name,level,mode,text,channelId,pos), onTextMessage(mode,text), onCreatureAppear/Disappear(c),
onCreaturePositionChange(c,newPos,oldPos), onCreatureHealthPercentChange(c,hp%), onPlayerPositionChange(new,old), onPlayerHealthChange(hp%),
onManaChange(player,mana,max,old,oldMax), onStatesChange(player,states,old), onAttackingCreatureChange(c,old), onWalk(c,old,new), onTurn(c,dir),
onUse(pos,itemId,stackPos,subType), onUseWith(pos,itemId,target,subType), onContainerOpen/Close/UpdateItem, onAddItem/onRemoveItem, onAddThing/onRemoveThing(tile,thing),
onMissle, onAnimatedText, onStaticText, onModalDialog(id,title,msg,buttons,enter,esc,choices), onSpellCooldown/onGroupSpellCooldown(iconId,ms), onInventoryChange, listen(name, fn(text,ch,pos)).
Player: hp() mana() hppercent() manapercent() maxhp() maxmana() lvl() mlevel() soul() stamina() voc() pos() posx/y/z() name() cap() freecap() speed() direction()
States: isParalyzed() hasHaste() isInPz() isPzLocked() isInFight() hasManaShield() isPoisioned()(sic) … hasCondition(PlayerStates.X)
Actions: say/talk(text) yell talkNpc/NPC.say talkPrivate(name,text) saySpell(text, cdMs) use(thing|itemId) useWith(item|id, target) useRune
attack(c) follow(c) cancelAttack() cancelFollow() cancelAttackAndFollow() walk(dir) turn(dir) autoWalk(pos, maxDist, params) findPath(from,to,maxDist,params)
Map: getSpectators([pos|creature],[multifloor|pattern]) getCreatureById(id) getCreatureByName(name) getPlayerByName(name) g_map.getTile(pos) canShoot(pos,dist) isTrapped(c)
Items: findItem(id) getContainers() getInventoryItem(slot) moveToSlot(item,slot,count) g_game.move(item,toPos,count) itemAmount(id)(vBot)
UI: setDefaultTab("Tab") UI.Label UI.Button(text,fn) UI.Separator UI.TextEdit(text,fn(w,text)) UI.Container(fn(w,items),unique) UI.TwoItemsAndSlotPanel
 UI.DualScrollPanel addIcon(id,{item=,text=,switchable=,movable=,hotkey=},fn) setupUI(otmlString,parent) UI.createWindow(name)
Log: info(text) warn(text) error(text) (bot console) · modules.game_textmessage.displayGameMessage(text)
Network/sync: BotServer.init(name, channel) BotServer.listen(topic, fn(name,msg,topic)) BotServer.send(topic, tableMsg) BotServer._websocket (nil if offline)
Other: Config.load/save(dir,name) json/encode/decode, HTTP.get/post, getDistanceBetween(p1,p2) (chebyshev), loadScript(path|url)
vBot extras (only if vBot loaded): target() cast(spell,ms) canCast(spell) getMonsters(range) getPlayers(range) isFriend(c) isEnemy(c) getSpellData castSpell
 CaveBot.isOn/setOff/gotoLabel/delay/walkTo/registerAction  TargetBot.isOn/setOff/allowCaveBot  vBot.isUsing / vBot.isUsingPotion

## Rules for robust scripts (apply every time)
1. Nil-guard every engine call: `g_game.isOnline()`, `player`, `creature:isRemoved()`, `g_map.getTile(p)` may be nil, `getPosition()` may be nil for removed creatures. Compare positions by fields (x,y,z), never `==` between tables.
2. Never block; build explicit state machines (`state = "IDLE"|"WALKING"|...` + timestamps). Rate-limit everything with `now - last >= cd`.
3. One action per tick per category: don't `autoWalk` every 50ms (cancels prewalk → stutter). Re-path only when target moved / path failed / timeout. Check `player:isWalking()`/`player:isAutoWalking()`.
4. Spells: cooldown via `modules.game_cooldown.isGroupCooldownIconActive(groupId)` / `isCooldownIconActive(iconId)` plus own timers; `getSpellData` may fail on custom servers — wrap in pcall and fall back to local timers.
5. Creature identity across clients: creature IDs are the same for all clients on the same server — prefer `getId()` over name+pos for sync.
6. BotServer is a public relay (bot.otclient.ovh): messages can be delayed/lost/out-of-order, offline after reconnects. Use a unique private channel, include sender + sequence/timestamp in messages, ignore stale (>N ms) messages, and treat it as hints, not truth. Throttle sends (≤ ~5/s per client); send on change + periodic heartbeat.
7. Keep per-tick work O(spectators); cache, avoid string building / json encoding each 50ms tick.
8. Wrap callback bodies in `pcall` and log once (`warn`) to avoid error spam and one script breaking others.
9. Turkish/any user text: keep UI labels short; storage keys ASCII.
10. Official Tibia (CipSoft) forbids bots; only use on OT servers whose rules allow it.

## Workflow
- New script: ask client (OTCv8 assumed), vBot loaded or standalone, server specifics (custom spells, protocol only if relevant).
- Read relevant source in the cloned repos instead of guessing signatures (`grep -rn "functionName" otclientv8/modules vBot`).
- Deliver drop-in files under `bot/` (loader + modules), validated by `scripts/check.sh`; behaviour tests in `spec/` with the fake clock (`spec/support/fake_otc.lua`).
- For multi-client systems: one file, role chosen by character name, shared protocol documented at top.

## Pitfalls seen in real scripts (verified against source)
- Sandbox has NO metatable to `_G`: client globals like `MouseLeftButton`(1), `MouseRightButton`(2), `KeyboardNoModifier`(0), `KeyboardCtrlModifier`(1), `KeyboardAltModifier`(2), `KeyboardShiftModifier`(4), `KeyEscape`, `scheduleEvent`, `connect` are **nil** inside bot scripts → define them locally with numeric values. (`modules.*` IS available, e.g. `modules.corelib`, `modules.game_cooldown`.)
- `macro(20, ...)` silently runs at 50ms. Don't advertise/assume faster.
- One giant macro doing everything: an exception anywhere aborts the rest of that tick (movement included). Split into independent macros or pcall each subsystem.
- BotServer heartbeats at 100ms from several clients flood the public relay → delayed/dropped packets → stale positions → oscillation. For on-screen members read positions directly from the map (`getCreatureByName`/`getCreatureById`, zero latency); use BotServer only for commands, off-screen catch-up, floor changes (≈2-4 msg/s/client max).
- Calling `BotServer.terminate()`/re-`init` from your script breaks vBot's own BotServer module (shared global). Reuse an existing connection when the channel matches.
- autoWalk + frequent `g_game.stop()` + micro steps from several guards = stutter/"fighting". Have exactly one movement arbiter that picks ONE intent per tick and only re-paths when the destination changed or progress stalled.
