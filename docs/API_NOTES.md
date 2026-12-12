# Verified OTCv8 API notes

### Eldervale client observations
- Confirmed in game that modules.game_tasks.show() opens tasksWindow. The Monsters tab has taskList with task_N children and infoPanel with activeTitle, infoName, infoKills and actionButton. Recheck those labels on every action.
- Monster exhibits return a level via getTitle(). Some exhibit names include trailing spaces.
- The reference callbacks expose onAddThing(tile, thing), onAnimatedText(thing, text) and onStaticText(thing, text). Use isEffect() before processing visual effects. The effect number alone is ambiguous.

**Target client:** OTClientV8 (user: "OTClientV8, protocol does not matter") + vBot.
**The user's own version is not verified yet** — no working example in the repo. Needed: `docs/PROGRESS.md` > "Expected from the user".

| Source | Version / commit | Note |
|---|---|---|
| OTCv8/otclientv8 | `aacfe3f1fe4b` (2023-02-26), `init.lua` APP_VERSION=1341 | bot sandbox: `modules/game_bot/` |
| OTCv8/otcv8-dev | `3d32139512cc` (2023-02-27), `src/main.cpp`: `g_app.setVersion("3.2")` | C++ -> Lua binding |
| Vithrax/vBot | `09d6816c817f` (2022-06-29), `vBot/version.txt` = 4.8 | vlib, CaveBot, TargetBot |

Pinned in: `scripts/versions.env` (REF_*). Download: `scripts/fetch-refs.sh` -> `.refs/`. Refresh the table: `python3 scripts/verify-api.py --write`.

## Sandbox facts (verified in the source)
- Bot scripts run in the `context` table, not `_G`, with no metatable: `MouseLeftButton`, `KeyboardCtrlModifier`, `AlignLeft` etc. are **nil** — `.refs/otclientv8/modules/game_bot/executor.lua` (context setup, no `setmetatable`).
- `macro()` minimum 50 ms (`functions/main.lua`: `if timeout < 50`).
- Bot loop ~10 ms (`bot.lua: check()` -> `scheduleEvent(check, 10)`); callbacks of the same type run inside a single `pcall` (`safeBotCall`).
- The config only auto-loads top-level `.lua` files (`listDirectoryFiles` is non-recursive, `executor.lua`).
- Files under `/bot/` are exempt from the decryption check, and reads are uncached (`otcv8-dev/src/framework/core/resourcemanager.cpp: readFileContents`).
- Write dir = `PHYSFS_getPrefDir(product, app)`: all windows of the same client share the same folder (`resourcemanager.cpp: setupWriteDir`).
- `error()` does **not throw** in the sandbox, it only prints a message (`executor.lua:145` `context.error = msgCallback("error")`). To stop the flow use `return`; for tests use a real runtime error.
- `HTTP.get(url, cb(data, err))` (`corelib/http.lua:10`, into the sandbox at `executor.lua:138`): cannot send headers/authentication -> public addresses only. `reload()` = `executor.lua:27` (used by vBot `ingame_editor.lua:6`).
- An unnamed `macro(ms, fn)` creates no UI switch and is on by default (`functions/main.lua:103`).
- Shield values: `.refs/otclientv8/modules/gamelib/const.lua:14-25` (ShieldWhiteYellow=1 ... ShieldYellowNoSharedExp=10).

## API used in the code -> source line
<!-- API-TABLE -->
| API | Source (file:line) |
|---|---|
| `g_game.attack` | `otcv8-dev/src/client/luafunctions_client.cpp:228` |
| `g_game.autoWalk` | `otcv8-dev/src/client/luafunctions_client.cpp:210` |
| `g_game.getAttackingCreature` | `otcv8-dev/src/client/luafunctions_client.cpp:304` |
| `g_game.getChaseMode` | `otcv8-dev/src/client/luafunctions_client.cpp:259` |
| `g_game.getLastWalkDir` | `otcv8-dev/src/client/luafunctions_client.cpp:329` |
| `g_game.getLocalPlayer` | `otcv8-dev/src/client/luafunctions_client.cpp:307` |
| `g_game.isOnline` | `otcv8-dev/src/client/luafunctions_client.cpp:294` |
| `g_game.partyInvite` | `otcv8-dev/src/client/luafunctions_client.cpp:244` |
| `g_game.partyJoin` | `otcv8-dev/src/client/luafunctions_client.cpp:245` |
| `g_game.partyShareExperience` | `otcv8-dev/src/client/luafunctions_client.cpp:249` |
| `g_game.setChaseMode` | `otcv8-dev/src/client/luafunctions_client.cpp:255` |
| `g_game.stop` | `otcv8-dev/src/client/luafunctions_client.cpp:212` |
| `g_game.turn` | `otcv8-dev/src/client/luafunctions_client.cpp:211` |
| `g_game.use` | `otcv8-dev/src/client/luafunctions_client.cpp:219` |
| `g_game.useWith` | `otcv8-dev/src/client/luafunctions_client.cpp:220` |
| `g_map.getCreatureById` | `otcv8-dev/src/client/luafunctions_client.cpp:134` |
| `g_map.getMinimapColor` | `otcv8-dev/src/client/luafunctions_client.cpp:171` |
| `g_map.getSpectators` | `otcv8-dev/src/client/luafunctions_client.cpp:136` |
| `g_map.getTile` | `otcv8-dev/src/client/luafunctions_client.cpp:129` |
| `g_map.isWalkable` | `otcv8-dev/src/client/luafunctions_client.cpp:173` |
| `g_resources.deleteFile` | `otcv8-dev/src/framework/luafunctions.cpp:250` |
| `g_resources.directoryExists` | `otcv8-dev/src/framework/luafunctions.cpp:240` |
| `g_resources.fileExists` | `otcv8-dev/src/framework/luafunctions.cpp:239` |
| `g_resources.listDirectoryFiles` | `otcv8-dev/src/framework/luafunctions.cpp:244` |
| `g_resources.makeDir` | `otcv8-dev/src/framework/luafunctions.cpp:249` |
| `g_resources.readFileContents` | `otcv8-dev/src/framework/luafunctions.cpp:246` |
| `g_resources.writeFileContents` | `otcv8-dev/src/framework/luafunctions.cpp:247` |
| `:getCreatures` | `otcv8-dev/src/client/luafunctions_client.cpp:476` |
| `:getDestination` | `otcv8-dev/src/client/luafunctions_client.cpp:706` |
| `:getDirection` | `otcv8-dev/src/client/luafunctions_client.cpp:523` |
| `:getGround` | `otcv8-dev/src/client/luafunctions_client.cpp:806` |
| `:getHealth` | `otcv8-dev/src/client/luafunctions_client.cpp:751` |
| `:getHealthPercent` | `otcv8-dev/src/client/luafunctions_client.cpp:507` |
| `:getId` | `otcv8-dev/src/client/luafunctions_client.cpp:390` |
| `:getItems` | `otcv8-dev/src/client/luafunctions_client.cpp:386` |
| `:getLevel` | `otcv8-dev/src/client/luafunctions_client.cpp:755` |
| `:getMagicLevel` | `otcv8-dev/src/client/luafunctions_client.cpp:759` |
| `:getMana` | `otcv8-dev/src/client/luafunctions_client.cpp:757` |
| `:getMaxHealth` | `otcv8-dev/src/client/luafunctions_client.cpp:752` |
| `:getMaxMana` | `otcv8-dev/src/client/luafunctions_client.cpp:758` |
| `:getName` | `otcv8-dev/src/client/luafunctions_client.cpp:389` |
| `:getPosition` | `otcv8-dev/src/client/luafunctions_client.cpp:382` |
| `:getShield` | `otcv8-dev/src/client/luafunctions_client.cpp:513` |
| `:getSource` | `otcv8-dev/src/client/luafunctions_client.cpp:705` |
| `:getTopUseThing` | `otcv8-dev/src/client/luafunctions_client.cpp:797` |
| `:getVocation` | `otcv8-dev/src/client/luafunctions_client.cpp:768` |
| `:hasCreature` | `otcv8-dev/src/client/luafunctions_client.cpp:813` |
| `:isAutoWalking` | `otcv8-dev/src/client/luafunctions_client.cpp:774` |
| `:isCreature` | `otcv8-dev/src/client/luafunctions_client.cpp:413` |
| `:isDead` | `otcv8-dev/src/client/luafunctions_client.cpp:539` |
| `:isItem` | `otcv8-dev/src/client/luafunctions_client.cpp:410` |
| `:isMonster` | `otcv8-dev/src/client/luafunctions_client.cpp:411` |
| `:isNotMoveable` | `otcv8-dev/src/client/luafunctions_client.cpp:428` |
| `:isNpc` | `otcv8-dev/src/client/luafunctions_client.cpp:412` |
| `:isPathable` | `otcv8-dev/src/client/luafunctions_client.cpp:817` |
| `:isPlayer` | `otcv8-dev/src/client/luafunctions_client.cpp:416` |
| `:isRemoved` | `otcv8-dev/src/client/luafunctions_client.cpp:540` |
| `:isWalkable` | `otcv8-dev/src/client/luafunctions_client.cpp:807` |
| `:isWalking` | `otcv8-dev/src/client/luafunctions_client.cpp:537` |
| `:setBackgroundColor` | `otcv8-dev/src/framework/luafunctions.cpp:572` |
| `:setColor` | `otcv8-dev/src/client/luafunctions_client.cpp:715` |
| `:setFont` | `otcv8-dev/src/client/luafunctions_client.cpp:714` |
| `:setHeight` | `otcv8-dev/src/framework/luafunctions.cpp:568` |
| `:setText` | `otcv8-dev/src/client/luafunctions_client.cpp:549` |
| `:setTextAlign` | `otcv8-dev/src/framework/luafunctions.cpp:705` |
| `:setTextWrap` | `otcv8-dev/src/framework/luafunctions.cpp:707` |
| `:setVisible` | `otcv8-dev/src/framework/luafunctions.cpp:484` |
| `:setWidth` | `otcv8-dev/src/framework/luafunctions.cpp:567` |
| `:stopAutoWalk` | `otcv8-dev/src/client/luafunctions_client.cpp:776` |
| `macro` | `otclientv8/modules/game_bot/functions/main.lua:9` |
| `hotkey` | `otclientv8/modules/game_bot/functions/main.lua:132` |
| `onPlayerPositionChange` | `otclientv8/modules/game_bot/functions/callbacks.lua:247` |
| `onCreaturePositionChange` | `otclientv8/modules/game_bot/functions/callbacks.lua:99` |
| `onCreatureHealthPercentChange` | `otclientv8/modules/game_bot/functions/callbacks.lua:104` |
| `onTextMessage` | `otclientv8/modules/game_bot/functions/callbacks.lua:69` |
| `onTalk` | `otclientv8/modules/game_bot/functions/callbacks.lua:64` |
| `onUse` | `otclientv8/modules/game_bot/functions/callbacks.lua:109` |
| `onUseWith` | `otclientv8/modules/game_bot/functions/callbacks.lua:114` |
| `onTurn` | `otclientv8/modules/game_bot/functions/callbacks.lua:169` |
| `findPath` | `otclientv8/modules/game_bot/functions/map.lua:144` |
| `findItem` | `otclientv8/modules/game_bot/functions/player.lua:148` |
| `getPlayerByName` | `otclientv8/modules/game_bot/functions/map.lua:66` |
| `walk` | `otclientv8/modules/game_bot/functions/player.lua:57` |
| `say` | `otclientv8/modules/game_bot/functions/player.lua:75` |
| `isInPz` | `otclientv8/modules/game_bot/functions/player_conditions.lua:30` |
| `isInFight` | `otclientv8/modules/game_bot/functions/player_conditions.lua:17` |
| `setDefaultTab` | `otclientv8/modules/game_bot/functions/ui_legacy.lua:51` |
| `storage` | `otclientv8/modules/game_bot/executor.lua:29` |
| `configDir` | `otclientv8/modules/game_bot/executor.lua:22` |
| `info` | `otclientv8/modules/game_bot/executor.lua:143` |
| `warn` | `otclientv8/modules/game_bot/executor.lua:144` |
| `dofile` | `otclientv8/modules/game_bot/executor.lua:102` |
| `reload` | `otclientv8/modules/game_bot/executor.lua:27` |
| `HTTP` | `otclientv8/modules/game_bot/executor.lua:138` |
| `onKeyDown` | `otclientv8/modules/game_bot/functions/callbacks.lua:49` |
| `onKeyPress` | `otclientv8/modules/game_bot/functions/callbacks.lua:54` |
| `addIcon` | `otclientv8/modules/game_bot/functions/icon.lua:5` |
| `UI.Label` | `otclientv8/modules/game_bot/functions/ui_elements.lua:205` |
| `UI.Button` | `otclientv8/modules/game_bot/functions/ui_elements.lua:7` |
| `UI.Separator` | `otclientv8/modules/game_bot/functions/ui_elements.lua:211` |
| `UI.MultilineEditorWindow` | `otclientv8/modules/game_bot/functions/ui_windows.lua:28` |
| `BotServer.init` | `otclientv8/modules/game_bot/bot.lua:22` |
| `BotServer.listen` | `otclientv8/modules/game_bot/functions/server.lua:76` |
| `BotServer.send` | `otclientv8/modules/game_bot/functions/server.lua:86` |
| `CaveBot.setOff` | `otclientv8/modules/game_bot/default_configs/cavebot_1.3/cavebot/cavebot.lua:181` |
| `TargetBot.setOff` | `otclientv8/modules/game_bot/default_configs/cavebot_1.3/targetbot/target.lua:182` |
| `modules.game_cooldown.isGroupCooldownIconActive` | `otclientv8/modules/game_cooldown/cooldown.lua:164` |
| `HTTP.get` | `otclientv8/modules/corelib/http.lua:10` |
| `modules.game_console.isChatEnabled` | `otclientv8/modules/game_console/console.lua:256` |
<!-- /API-TABLE -->
