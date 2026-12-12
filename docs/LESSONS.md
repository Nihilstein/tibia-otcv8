# Verified fixes (symptom / cause / fix / test)
When a new bug arrives, search here first. Keep each entry short.

### Bot constants are nil (MouseLeftButton, KeyboardCtrlModifier, AlignLeft)
- Symptom: comparison always false / `attempt to perform arithmetic on a nil value`.
- Cause: the bot sandbox `context` has no metatable to `_G` (`executor.lua`).
- Fix: define the numeric values locally (`Party.K`, `setTextAlign(5)`).
- Test: luacheck/LuaLS catch `undefined global` (`scripts/check.sh`).

### Same floor-change event twice -> duplicate transition record
- Symptom: the follower tries the same stairs transition twice.
- Cause: `onPlayerPositionChange` can arrive again with the same (old,new).
- Fix: skip if the last record has the same from/to and is <1500 ms old (`bot/party/modules/30_follow.lua`).
- Test: `spec/core_edge_spec.lua` "same floor-change event twice".

### luarocks.org is blocked on the cloud network
- Symptom: `luarocks install busted` 403.
- Fix: install busted from the Ubuntu package with a pinned version (`lua-busted=2.2.0-1`, `scripts/versions.env`).
- Test: `scripts/setup-cloud.sh` in a clean environment.

### A wrong API name (g_game.atack) passed the checks
- Symptom: `scripts/check.sh` green but in the game `attempt to call field 'atack' (a nil value)`.
- Cause: the type generator overwrote the `g_game` class with `---@type any` as a sandbox value; luacheck treated `g_game` as a free global.
- Fix: `scripts/gen-types.py` does not overwrite classes + generates `g_*` field lists (read_globals) in `.luacheckrc`.
- Test: temporary `g_game.atack` example -> luacheck W143 + LuaLS undefined-field; after fixing, CHECK OK.

### error() does not stop code in the sandbox
- Symptom: code keeps running after `error("...")`; the "corrupt file" test does not produce the expected error.
- Cause: `context.error` is a message printer (`.refs/otclientv8/modules/game_bot/executor.lua:145`), not Lua's `error`.
- Fix: stop the flow with `return`; in tests simulate the corrupt file with a real runtime error (`local x=nil; x.y=1`).
- Test: `spec/update_spec.lua` "even if core is broken the updater downloads the fix and reloads".

### Follower enters a portal/stairs unintentionally
- Symptom: while following, the character walks into a portal or stairs by itself (also happened in V4.4.10).
- Cause: `findPath(..., {ignoreNonPathable=true})` draws paths through portal/forcefield squares (they have no minimap colour, only "not pathable"); the stop-position choice did not check this either. Stairs: OTCv8 `map.cpp` findEveryPath colour 210-213 + not pathable -> the code only checked 210.
- Fix: do not use `ignoreNonPathable`; `F.isUnsafe` = learned transition + minimap 210-213 + `tile:isPathable()==false`; single steps and the stop position check it too (`bot/party/modules/30_follow.lua`).
- Test: `spec/follow_safety_spec.lua` (red first: it entered the portal in both scenarios).

### Leader walking diagonally backwards gets stuck on followers
- Symptom: the leader (facing north) wants to walk south-east with Numpad3, the followers behind do not make way; stuck ~1.5 s.
- Cause: a diagonal key does not turn the character (no onTurn); followers computed "front" from the direction the leader was facing.
- Fix: the leader broadcasts the walk key's direction as `state.intent` via `onKeyDown/onKeyPress` (WASD only while chat is off); followers treat this direction as "front" for 800 ms, stop position/stepping aside follow it (`bot/party/modules/30_follow.lua`).
- Test: `spec/formation_spec.lua` "diagonal backwards" (without key info the leader is blocked 150 -> red; now <=30).

### g_clock / next / unpack / select are nil inside the bot
- Symptom: in the game `[string "party/core.lua"]:210: attempt to index global 'g_clock' (a nil value)`; the checks were green.
- Cause: the sandbox only provides the values put into `context` in `executor.lua:80-128` (as g_* only g_resources/g_game/g_map/g_ui/g_sounds/g_window/g_mouse/g_keyboard/g_things/g_settings + partial g_platform; from Lua NO next/unpack/select/rawget). The type/luacheck list and the fake client were generated from all C++ globals.
- Fix: use `now` for time (executor.lua:149/173); `pairs`+break instead of `next`. `scripts/gen-types.py` now generates only what the sandbox provides and writes `stds.otcv8_sandbox` for `bot/`; the fake client does not provide `g_clock/next/unpack/select`.
- Test: all busted tests run on the fake client without `g_clock` (42 red before); temporary `next/select/g_clock` example -> luacheck W113.

### Eldervale: mana normalized to 0-100 -> druid never heals
- Symptom: sio/mass heal is never cast (silently); `getMaxMana()` returns 100.
- Cause: the server is high-stat and may send mana as a percentage (the server's `vBot/vlib.lua` patch); `mana < sioMana(140)` is always true.
- Fix: `P.hasMana(cost)`: if max<=100 and cost>100, do not check (if the server says "not enough mana" it tries again). `50_heal.lua`, `60_spells.lua`.
- Test: `spec/eldervale_spec.lua` (red first).

### A placeholder name deleted a real character
- Symptom: (caught before it happened in the game) the user's character really is called "Tank"; when another client presses "Add this character", Tank is removed from the list and the leader changes.
- Cause: the setup screen treated the old example names (Tank/Support/Mage) as empty.
- Fix: no placeholder-name logic; empty = "" (`bot/party/modules/95_setup.lua`). Names are empty in the default config.
- Test: `spec/setup_spec.lua` "real character name 'Tank'" (red first).

## Follower does not enter the portal the leader entered
- Symptom: the leader enters a portal, the follower stops next to the portal (game: Tank entered, Nihilstein did not).
- Cause: with a real portal there is first a step onto the portal square (A->P), then the teleport (P->D). selfMove recorded `from=P` (portal) and `enter=P+dir`; since the portal square is not pathable, `goTo(from)` cut the path in front of the portal. Also, if the target was on the same floor/visible (behind a wall) the transition was never tried.
- Fix: in 30_follow.lua on a single-square step `lastStep.portal = not tile:isPathable()`; on teleport `from=previous square, enter=P`. runTransition `goTo(from, {allowUnsafeLast=true})`. Same floor + no path (findPath ignoreCreatures) -> the leader's transition is used.
- Test: spec/follow_safety_spec.lua (far portal, portal behind a wall). The fake client now models the portal in 2 steps (fake_otc.lua W:step + teleportAt).

## Portal destination on screen: follower stays on the old trail (LINE/AUTO)
- Symptom: the leader enters a portal, the destination is close/on screen; followers stop on this side of the portal ("AUTO-LINE").
- Cause: lineSlot used the leader's trail without checking for a break: squares before the teleport (the other side of the portal) were chosen as the target. Also, because "a path exists" the transition was never tried (even if the path was 60 squares).
- Fix: lineSlot stops when it sees a break in the trail (floor difference or >2 squares). On the same floor, if the walking path is more than 4 longer than going through the portal (dist(from)+1+dist(to,leader)) the leader's transition is used.
- Test: spec/portal_matrix_spec.lua (open, near/river). Full matrix: PORTAL_FULL=1 busted spec/portal_matrix_spec.lua (~70 s, 40 scenarios).
- Diagnostics: on the panel "My last transition: portal ..." (leader) and follower status "going to transition (portal x,y)" / "leader far, no transition (record N)".

## "Update" is pressed, it says "up to date" but the version is old
- Symptom: old version on the panel + "Update: up to date" (while the new version is already released on main).
- Cause: the raw.githubusercontent.com branch address is cached on the CDN with max-age=300 and IGNORES the `?t=` query (different query, same source-age). The client gets a manifest up to 5 min old.
- Fix: the updater first gets the sha via `api.github.com/repos/<o>/<r>/git/ref/heads/<branch>` (60 s cache), downloads the manifest + files from `raw.../<sha>/...`. If the API is unreachable it falls back to the branch address.
- Test: spec/update_spec.lua "even if the GitHub cache (CDN) serves an old manifest...", "if the GitHub API is down...".

## Leader locks up walking towards followers in a one-square corridor
- Symptom: the leader turns back in a corridor and walks towards the followers, cannot step (test: 3000 blocked).
- Cause: the follower in the front cone cannot step aside; the member behind it (outside the cone) never moves. Also, when the LINE target stayed behind the leader (unreachable), the escape condition (target in cone) was not met.
- Fix (equivalent of the old V4.4.10 yield): a follower in the cone that cannot make progress for 300 ms steps away without looking at the target; if there is no side, it escapes away from the leader (forward). A member in the lane (forward <= frontGuard+3, side <= 1) escapes forward if the member behind it has no room to step aside (chain). In open areas the side is preferred (so the formation is kept).
- Test: spec/stuck_spec.lua (corridor reverse order, turning back in a corridor, door gap, no keys).

## Screen icons overlap when a new icon is added
- Symptom: after an update the bottom icons (TARGET/BUFF/EXETA/NPC/LOOT/ROAM) overlap, one is not visible.
- Cause: vBot `addIcon` (functions/icon.lua) writes the first position to `storage._icons[id]` and ignores later x/y defaults. Old icons stay in the old layout, new ones are placed according to the new layout.
- Fix: 92_icons keeps a signature of the icon set + size (`storage.partyIconLayout`); when the signature changes `storage._icons.party_*` is deleted and the new layout is applied. Within the same set, a position moved with Ctrl+drag is kept.
- Test: spec/icons_spec.lua "when a new icon is added old saved positions are reset...".

## Roam does not explore the map, goes back and forth over a short distance
- Symptom: ROAM on, there are unexplored places on the minimap but the leader keeps going back and forth in the same small area.
- Cause: `g_map.getMinimapColor` returns 255, NOT 0, for an unseen square (minimap.h:46 `MinimapTile() color(255)`; colourless ground is also 255, tile.cpp:472). The "seen" flag is not exposed to Lua. Because the code assumed 0 = "not seen", the exploration frontier was never found; it only "hunted" between areas around the start (radius 50).
- Fix: 255 = unknown; squares with 255 seen on screen are kept in the `known` table. Frontier search is relative to the current position, not the start (30 -> 60 -> maxRadius 150), sparse scans use rays; penalty for going back the way it came (backPenalty). The fake minimap now returns 255 too, `W.nocolor` = colourless ground.
- Test: spec/roam_spec.lua "no limit tied to the start..." (old code: farthest x 59).

## Comes next to the Box/Orb and stops, does not step on it
- Symptom: the character waits on the square next to the Orb.
- Cause (probable, to verify in the game): the item square is not "pathable"; `F.isUnsafe` takes it for a portal and cuts the last step of the goTo path (`cutUnsafe`). findEveryPath allows the target square to be non-pathable (map.cpp:1349), so a path is found but the last step is cut.
- Fix: pickup goTo `allowUnsafeLast = true`; items on stairs/learned portal squares are skipped with `F.isUnsafe(p, true)`.
- Test: spec/pickup_spec.lua "steps on the Orb even if its square is not pathable" (`W.itemNotPathable`).

## NPC sync: follower does not repeat anything after "hi" and the first line
- Symptom: the leader talks to an NPC; the follower says hi (and the line typed in the default channel), but not what was typed in the NPC tab.
- Cause: a message typed in the NPC tab (MessageModes.NpcTo) does NOT COME BACK from the server (TFS playerSpeakToNpc only forwards it to the NPC); console.lua sendMessage prints it on the client itself. onTalk never sees it. The fake echoed it too, so the test did not see it.
- Fix: the leader sees every typed message before it is sent with `modules.game_console.addFilter`; if the active tab is `npcChat` it records it (the filter returns false, the message goes out normally). On reload the old filter is removed via `gc._partyNpcFilter`. Fake: mode 11 is not echoed, `cl.type(text, npcTab)` simulates the console.
- Test: spec/npc_spec.lua "what is typed in the NPC tab...".

## Server info after a spell was missed (cooldown/error not learned)
- Symptom: spells are cast but the book has no cooldown/group/error; a spell whose level is too high is tried over and over.
- Cause: first `say()`, then the record (`noteCast`). If the server reply arrives immediately it is processed while there is no record. Also, when a new spell overwrote the 700 ms window before it ended, the previous one was not evaluated.
- Fix: record BEFORE `say()`; when a new record is opened, `finish` the previous one.
- Test: spec/profile_spec.lua (level, noeffect word, learning custom spells).

## Eldervale !spells format and single/area distinction
- Format (verified, user output): "Spells for Level N" header + "words - Name : mana" lines; mana may be a percentage like "95%" (manaPct). Examples: spec/fixtures/eldervale_spells_{knight,paladin}.txt.
- Custom spell names do not fit the word pattern ("exori fury" area, "exori gran mas hur" area). Melee hits (exori ico) have no missile: "no missile = area" is WRONG.
- Fix: the number of monsters whose health drops in the 500 ms after the spell (onCreatureHealthPercentChange): 2+ -> area vote, only the target (while another monster is next to it) -> single vote, missile -> 2 single votes; it becomes final once there is a 2-vote difference (other members' hits may interfere).
- Test: spec/profile_spec.lua "Eldervale !spells...", "melee...".

## Followers do not cast spells (including haste) - auto profile
- Symptom: in the game the followers do not cast utani hur or attack spells.
- Probable causes (no in-game log, shown with realistic tests):
  1) Mana arrives as 0-100 percent (high-stat OTX): `P.hasMana(60)` is false at 40% mana -> never casts. Fix: no mana check if maxMana <= 100 (if the server says "not enough mana", needMana is learned).
  2) Custom spells send no cooldown notification -> "noeffect" after 2 attempts -> never cast again. Fix: spells in the !spells list never become noeffect; missile/monster damage/mana drop also count as proof of success.
  3) Loose error matching: "advanced to Level 501" disabled the spell as "level". Fix: full sentence fragments.
  4) "exhausted" spam: the group cooldown of spells without notifications was unknown. Fix: standard group cooldown for verified spells (2000/1000/2000), exhausted -> the group waits 1 s.
- Book version (bookVer 2): old wrong disables are cleared once. "waiting: ..." diagnostics on the panel.
- Test: spec/profile_spec.lua "in-game conditions...".

## Support spell mistaken for an attack (Wild Growth, party spells) - auto profile
- Symptom (druid/sorcerer list): `exevo grav vita` was taken for an area attack (group 1) because it starts with "exevo", `utori mas sio` was taken for an area attack because of " mas " and "utori" -> with 3+ monsters a path-blocking bush / a 600-mana party spell would have been cast.
- Fix: `B.notAttack(w)` (contains "sio", ^exevo grav/pan/con) -> no group/kind is guessed; 65_auto does not put it in the attack list even if the group is 1 (old book, server notification).
- Test: spec/profile_spec.lua "Eldervale !spells (druid + sorcerer)...", "even if the server says group 1...".

## Eldervale client is 8.6: 12.x item ids are not found
- Symptom: runes/potions are never used. The user's config.otml: `client-version: 740`, `things: 860/Tibia.dat`, host `...:860`.
- Cause: the RUNES table had 12.x ids (SD 3155...). 8.6: SD 2268, GFB 2304, UH 2273, IH 2265, potions 7618/7588/7591/8473 (health), 7620/7589/7590/8472 (mana).
- Fix: 8.6 ids first; an unknown item used on yourself by hand is learned from the health/mana gain (potheal/potmana).
- 8.6 has no spell cooldown packet (onSpellCooldown never arrives): proof of success is missile/damage/mana; haste/shield are verified via the condition icon (if it does not appear 3 times, "condition" is disabled, retried after retryMin).
- Test: spec/rotation_spec.lua.

## Roam: stuck in a PZ, waiting on a far target
- Symptom: on a teleport arrival PZ platform "You may not attack a person while you are in a protection zone", the tank does not leave; roam is slow and waits now and then.
- Cause 1: a monster nearby -> "combat" -> g_game.attack is rejected -> retried every 500 ms, never walks.
- Fix 1: while isInPz() do not attack, walk to the nearest reachable monster (monsters cannot enter a PZ -> it walks out). If the target's health does not drop, it cannot get closer and it is not adjacent, drop it after 8 s (roam.fightStuckMs) (cancelAttack, ignore for 30 s).
- Cause 2: the exploration target was up to 150 squares away but F.goTo searched with follow.maxPath (60) -> no path -> wait stuckMs (6 s) -> mark as "bad" -> new one. Also, unreachable frontiers behind a wall were tried one by one (4 each).
- Fix 2: goTo opts.maxPath (roam passes pathLimit); the 3x3 block of an unreachable target is excluded for 5 min.
- Test: spec/roam_spec.lua "teleport arrival...", "far frontier...", "on an unreachable target...".

## Follower loses the leader / does not return after dying
- Symptom: with the leader far off screen "leader far, no transition"; a dead follower stays in the temple.
- Cause: F.goTo findPath(maxPath 60): no long path -> it never walked. The transition log only kept the last 6; the dead follower's F.done skipped old transitions.
- Fix: if there is no path and the target is >7 squares away: LocalPlayer:autoWalk(dest) (client async findPath, 50000 complexity, continues by itself after 127 steps; localplayer.cpp:257). Transition log 20. Death: 25_revive game_playerdeath.reset + client_entergame.CharacterList.doLogin (the client's "Ok" button), F.done reset. UNVERIFIED: whether Eldervale drops the connection on death.
- Test: spec/lost_spec.lua.

## In the game: "no spell list (vocation?)" + roam stuck in a PZ (config.lua:230)
- Symptom (screen): on the panel everyone shows "Auto: waiting, no spell list (vocation?)"; in the console "roam: /modules/game_bot/functions/config.lua:230: attempt to index field 'switch' (a nil value)"; "Slow macro (209ms)".
- Cause 1: the Eldervale 8.6 protocol does not send the vocation (no parsePlayerInfo) -> getVocation() = 0 -> the built-in list was not loaded.
- Fix 1: B.loadBuiltin uses the config role (P.role) if the vocation is 0; on load the console shows "Auto profile: <role> (vocation N), X spells, level L".
- Cause 2: the server's vBot CaveBot throws in isOn() -> the roam turn broke every time (it never reached the PZ exit).
- Fix 2: P.botOn(bot) with pcall; CaveBot/TargetBot use it everywhere.
- Cause 3: in a PZ the "go next to the monster" target stayed at the platform edge (monsters do not enter a PZ). The client does not know PZ squares (the tile flag is not sent by the server).
- Fix 3: isInPz() + minimap colour are learned on the square it stands on; it goes to a free square that is not PZ / has a different colour. When the floor changes via teleport, roam does not stop and continues on the new floor.
- Slowness: one exploration ring per turn; spectators queried once on PZ exit.
- Test: roam_spec "teleport arrival in a protection zone...", "to another floor via teleport...", profile_spec "the 8.6 client does not send the vocation...".

## Roam going back and forth / stuck in a fixed place (after the map is explored)
- Symptom: while roaming automatically the tank goes back and forth between two places, sometimes waits in place.
- Cause 1 (in simulation 35 of 52 choices were A-B-A): hunt score heat*10; the heat of areas with dead monsters stayed with a 10 min half-life -> ping-pong between two old hot areas.
- Fix 1: the heat of an area seen on screen without monsters is cleared; hunt goes to the area not visited for the longest time (60 min cap) -> a tour.
- Cause 2: a target it got stuck on could be chosen again after 60 s. Fix: per block, a duration that doubles on each stuck (1..30 min).
- Cause 3: if the server cancels the attack immediately, endless waiting in "combat". Fix: after 6 attempts / 2.5 s on the same monster, ignore it for 30 s.
- Cause 4: with the map explored, 2 rounds of frontier search on every target choice. Fix: if a full scan finds no frontier, only the near ring for 60 s.
- Test: roam_spec "no ping-pong...", "if it always cancels the attack...".

## Mana rune not used / tank stuck when entering the spawn PZ
- Symptom 1: the followers have mana runes in the backpack, mana runs out, they do not use them.
- Cause 1: Eldervale's mana rune is server-specific (id not in the RUNES list); it was only learned after using it once by hand. The 8.6 dat has no item names.
- Fix 1: 56_identify: one g_game.look on an unknown multi-use item in the backpack; "You see 12 mana runes." -> potmana / heal rune -> heal / health potion -> potheal. Result in P.store.looked (no repeated look), added to B.RUNES.
- Symptom 2: when the tank enters the spawn PZ it goes in and out on the spot (in simulation 38 PZ entries in 40 s).
- Cause 2: the monster is on the far side of the PZ; attack -> server chase leads through the PZ -> attack cancelled in the PZ -> pzExit takes it back out -> attack again. Also, while walking, pzExit turned it back on a target across a PZ.
- Fix 2: if it entered a PZ within 2 s after attacking (R.pzChase), cross the PZ to a non-PZ square next to the monster (15 s, otherwise ignore for 30 s). If the target is outside the PZ, no pzExit while passing through the PZ.
- Test: rotation_spec "identifies an unknown mana/heal rune in the backpack with look...", roam_spec "monster behind a PZ strip..." (fake W.serverChase).

## Low-level spells / no AoE / runes not used (backpack)
- Symptom: followers cast strike but not UE; MR and UH are in the backpack but they do not use them.
- Cause 1: area decision "2+ monsters within my 3 squares"; in formation the follower is 3-5 squares behind the leader -> never UE.
- Fix 1: area spells use their own radius (sureKind: exevo gran mas 5, exori/exori gran 1, exori mas/exevo mas san 3).
- Cause 2: the single/area vote is disturbed by party members' hits (Lightning taken for "area").
- Fix 2: standard Tibia words have a fixed kind (kindSure, no vote); BOOK_VER 4.
- User request: always the strongest (level) spell; same level = one tier; if the strongest is ready within <= waitBestMs (2.5 s), wait. 8.6 has no cooldown notification: "exhausted" while the group is free -> e.cd = time since the last success (+0.5 s). An attack spell that silently does nothing becomes "noeffect" after 5 attempts (retried after retryMin) -> it does not get stuck waiting for the strongest.
- Cause 3: findItem only searches OPEN containers; backpack closed -> item "missing".
- Fix 3: 57_bags opens the backpack + sub-bags at login, writes the ids to P.store.seenItems, looks (56_identify fast), closes what it opened. A seen item in a closed backpack is used with g_game.useInventoryItemWith (0xFFFF, the server's vBot healer does the same); "Sorry, not possible" -> missing for 2 min.
- Test: profile_spec "follower behind (4-5 squares)...", rotation_spec "backpack closed...", "strongest single target: long cooldown...".

## Does not relog after dying / does not return from the temple / roam slow
- Symptom 1: the follower stays in the death window after dying and does not return to the party.
- Cause 1: in 8.6 the connection closes on death; game_bot onGameEnd -> clear() -> all macros/schedules are deleted, the bot code never runs after death.
- Fix 1: at the moment of death (creatureHp <= 0) use modules.game_bot.scheduleEvent (sandbox __index = _G -> global dispatcher, survives the bot cleanup) to run game_playerdeath.reset + CharacterList.doLogin after reviveMs.
- Symptom 2: no path from the temple to the leader (separate area, portal needed); the follower stays in the temple.
- Fix 2: transition records form a persistent route graph (P.store.routes, shared between members); on a far/non-progressing follow the first transition is chosen with Dijkstra; an unreachable transition is excluded for 5 min.
- Symptom 3: roam never walks to a far frontier. Cause: g_game.autoWalk in 8.6 rejects paths longer than 127 steps ("Auto walk path too great"). Fix: goTo cuts the path to 100 steps.
- Symptom 4: roam slow/stuttering. Cause: every turn the whole screen + ring minimap queries (~11k/s). Fix: frontier set (only newly visible strips), a single colour query.
- Test: lost_spec (death drops the connection + relog, town portal), roam_spec "single frontier 143 steps away", formation_spec "with server latency...".

## Followers line up in front of the stairs in a dead-end corridor and lock the leader
- Symptom (game screen): one-square corridor, stairs at the end; 3 followers in a row, Tank cannot turn back and go down.
- Cause 1: when the leader walks towards the followers they escape forward (make way); because the stairs count as an "unsafe square" they do not step on them -> nowhere to escape, the leader cannot pass.
- Cause 2: in CHAIN making way looked at the direction/intent of the anchor (the member in front), not the leader -> they never escaped.
- Fix: if there is no square to escape to and the square in front is stairs (minimap floor colour or a recorded floor transition; not a portal) -> step on it; after going down, do not go back up for 6 s until the leader comes (escapeHoldMs), step away from the arrival square. Making way is relative to the leader in every mode.
- Test: formation_spec "AUTO/CHAIN: dead-end corridor + stairs...".

## Tank gets stuck between followers while roaming
- Symptom (game screen): ROAM on, at the map edge (black void above) the tank is between two followers, not moving.
- Cause: followers only made way based on the leader's ARROW KEY intent; while roam (the bot) walks there is no intent -> the follower stays in front. The leader also diverts to a long path around the member (~28 s around in a corridor) or gets stuck.
- Fix: the leader's F.goTo broadcasts the intent on the walk command (F.setIntent, like a key); if only a party member blocks it, take the straight path instead of a detour (> straight + 4). When roam gets stuck, a diagnostic line "Roam stuck: ... next to me: ..." in the console.
- Test: formation_spec "roam (bot walking) turning back in a corridor...".

## Followers go to other spawns instead of next to the leader
- Symptom: while the leader roams, the followers go to another spawn (via a portal).
- Cause: in 5.0.0-07e2f685 "far" became more than 8 squares and when far the recorded route plan (Dijkstra) was used. Walking cost is straight-line distance (unaware of walls): if a nearby portal's destination was close to the leader as the crow flies (but a closed-off other spawn), the portal was chosen.
- Fix: on the same floor the route plan is only used if direct walking made no progress for 15 s; if even the leader's own transition is farther than walking to the leader, walk first.
- Test: lost_spec "same floor, far leader: does not enter a nearby portal to another spawn...".

## Characters stop casting attack spells after a while (Eldervale)
- Symptom: they cast at first, then no attack spell at all.
- Cause: the "silent failure" rule (no trace in 5 tries -> off for 30 min) also applied to server-list spells. Eldervale sends no cooldown packets, mana arrives as a percent (0-100) and monster HP is very high -> even a real strike leaves no trace (hp percent / mana unchanged) -> every attack spell was turned off as "noeffect".
- Fix: the rule only applies to words not in the list (client table / guess). Old "noeffect" entries of listed spells are re-enabled when the list loads (addSpell).
- Test: profile_spec "a server-list spell is not turned off even if it leaves no trace...". The fake server no longer sends an event when the hp percent does not change.

## Followers returning from town go to another spawn first
- Symptom: after death the follower takes a town portal to the wrong spawn, then comes back and only then joins the party.
- Cause: once the leader's last 20 transitions no longer hold the way in (stairs while roaming), the route plan (Dijkstra) costs walking as straight-line distance through walls -> the town portal whose arrival is closest to the leader as the crow flies wins. Also "direct walk makes no progress" stayed set after a portal, so in the right area it went back to town.
- Fix: learned walk links (`r.next`: after arriving via r I walked to q) + the leader publishes the transition it arrived through (`state.ent`, cleared on death); unseen walk legs cost `routeUnknownCost` (200) extra. A transition resets the no-progress flag.
- Test: town_return_spec (two town portals, with and without the leader's records).

## A follower left behind stands AFK and never finds the group
- Symptom: one member falls far behind (blocked / stuck), the group moves on, it stands still ("leader far, no transition").
- Cause: off screen, walking relies on the client's long path search (LocalPlayer:autoWalk -> map.cpp newFindPath: 50000-node limit, gives up after > 50 unseen tiles); when it fails nothing moves.
- Fix: every member publishes footprints (`state.crumbs`, every 3 tiles, last 40); a far follower that makes no progress for 4 s walks to the leader's newest footprint on screen it can path to, step by step. Footprints are cleared on death.
- Test: lost_spec "left behind far away and the long path search fails..." (fake `W.longWalkFails`).

## Characters cast a weaker spell instead of their strongest (e.g. paladin exevo mas san instead of exevo judgement)
- Symptom: all vocations; the level-100 custom spell is rarely cast, a lower one is spammed.
- Cause: the kind of custom words is guessed ("exevo ..." = area) and corrected by hits ("single"); single targets were limited to 4 tiles, and followers stand 4-6 tiles from the target -> the strongest was skipped every time.
- Fix: single target range default 7 (shrinks by itself on "too far"; old 4 migrated); an area spell whose kind is only guessed is also cast when the target is in range.
- Test: profile_spec "strongest listed spell is spammed even when its words look like another kind (single/area)".

## The tank never used UH
- Cause: with UH and MR both at 99%, "lower percent first" always picked MR (the tank's mana is always below its hp).
- Fix: both needed -> UH first below potHp, otherwise they take turns.
- Test: profile_spec "UH and MR both needed for long...".

## Runes not used while the bag is closed
- Cause: some servers refuse hotkey use (useInventoryItemWith, position 0xFFFF) -> "Sorry, not possible."; the login scan closed the bags again.
- Fix: bags holding a rune/potion stay open after the login scan (profile.keepRuneBags); on "Sorry, not possible." for a rune/potion the bags are opened again (at most once a minute) and the item is used from the bag.
- Test: rotation_spec "server refuses hotkey use and the bag was closed by hand..." (fake `W.noHotkey`).

## The strongest spell is still not the one being cast (knight exori gran / utori kor instead of exori fury, mage exevo gran mas flam)
- Symptom: all vocations; the bot casts the 2nd, 3rd... spell of the list, down to weak ones like utori kor.
- Cause: 8.6 server = ONE exhaustion shared by all attack spells, no cooldown packets. The bot modelled "own cooldown + 2 s group cooldown": every "You are exhausted" was booked as the own cooldown of the spell just tried (measured from the last PROVEN cast, up to 2 min), and the attack cast the next ready spell of the list -> it got blamed too -> walked down the list. Reproduced: rotation_spec with a shared 4 s exhaustion gave "exori fury x56, exori gran x56, utori kor x28" on the old code.
- Fix: ONE attack spell = the strongest usable one (level ok, not refused by the server). Cooling down / no mana / "exhausted" -> wait and retry it; a weaker spell is never cast in between (only a real cooldown with more than `waitBestMs` = 10 s left lets the next one through; target out of its range -> runes). Cooldown learning uses the last cast without an error answer, one "exhausted" only nudges, guesses decay; guessed cooldowns stored before are forgotten once (`store.cdFix`). One action per 300 ms. A "not enough mana" guess expires after 5 s (percent mana).
- Rule: with no cooldown packets never infer per-spell cooldowns from one "exhausted"; do not fall back to weaker spells.
- Test: rotation_spec "shared 4 s exhaustion, 4 vocations at level 150: each one says only its strongest attack spell" (red on the old code), "late 'exhausted' answers do not inflate...", "knight level 150 spams exori fury...".

## The leader walks by itself with roam off; followers do not enter the leader's portal
- Symptom: in the teleport room the leader keeps walking somewhere without any key; the members stay behind when the leader takes a portal.
- Cause: the hidden talent module (76_talent) walked every member - the leader too after 3 s without a key - to each "Do you see me?" text, also in a protection zone, and followers stayed "busy" (follow paused) up to 30 s per talent.
- Fix: nothing in a protection zone; the leader is only walked while the roamer is on (with roam off it just right-clicks a talent it stands next to); followers only go for talents within `talent.leash` (12) tiles of the leader on its floor, otherwise following comes first.
- Rule: a new module that walks must never move the hand-played leader unless roam is on, and must give way to following.
- Test: talent_spec "protection zone...", "the leader leaves through a portal while the followers are at a talent...", and the leader assertions in "text above an object".

## Followers do not cross fire/poison/energy fields
- Symptom: a field lies in a narrow passage (bridge); the followers stand in front of it while the leader is on the other side.
- Cause: fields are "not pathable" like portals; the path search and `F.isUnsafe` refused every not-pathable tile.
- Fix: `F.isField` (8.6 field item ids + `follow.fieldIds`, and learned: a tile a player walked onto and off again with normal steps) is safe; `F.path` first searches without fields, and when there is no way (or only a detour longer than `follow.fieldDetour` 6) through them - never through another not-pathable tile (possible portal). Off: `follow.walkFields = false`.
- Test: field_spec (known id, learned custom id, unknown tile not entered).
