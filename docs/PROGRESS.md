# Status / memory (across sessions)

- EldervaleAI 1.9.3 coordinates four independent task panels, validates three free slots at most, uses monster exhibits and visible level titles to choose gates, and remembers separate NPC objectives. A live group finished its first hunt and hidden point, left through the arrival orb, refilled the open slot and entered the second hunt. Daily Tasker requires level 300. Cedrik mission 11 requires a shrine, boss and per-player report.
- Automatic hunts prioritize a nearby hidden marker. Movement uses local map edges, optional private direction hints, repeated effects and nearby fixed scenery. Effects do not award points. Followers can target different matching creatures near a healthy tank. The offline suite passed 114 cases before release.

- EldervaleAI 1.8.1 keeps orbital portal items out of follow and stair-dodge paths. Hunting Room greetings explicitly select the task or mission keyword. Trading stays disabled. In the hall the monster exhibits above portals are destination hints.

- EldervaleAI 1.8 recognizes the client’s confirmed blue chest and portal types, accepts server quest completion with a permanent point, remembers confirmed participants and prioritizes the local Hunting Room NPC list. Only a specific quest receipt counts, a hidden point alone never counts.

- EldervaleAI 1.7 now skips ordinary treasure chests, checks explicit reward or large blue chest wording, scans minimap paths beyond the viewport and temporarily excludes repeated endpoints. During expeditions it protects nearby allies instead of chasing distant spawns. A confirmed finish can lead to a known return and another labelled quest. The local survey is private.

- EldervaleAI 1.6 recognizes a fixed treasure chest in an active stage, checks the actual container again at use time and records individual server confirmations. Selected Eldervale Wiki facts support gate levels, hunt names and receipt recognition. Site item numbers are distinct from client IDs.

- EldervaleAI 1.5 supports continuous short paths, haste with effect confirmation and a shared team preference in auto/farm. A previously paused expedition can resume on a confirmed checkpoint or observed successor after manual reentry. Automatic releases still wait for all four in PZ.

- EldervaleAI 1.3 tracks per-area hidden talent progress, rejects unchanged counters as rewards, maps corridors and processes simple NPC touch/press instructions. Per-member confirmations and private observations remain local. Real custom-server messages can differ from the offline fixtures.
- EldervaleAI 1.2 adds leader-led travel along previously observed private edges, portal ID discovery, return-loop protection and waiting for all four after a transition. Local expedition files and observations are excluded from the public release.

## User preferences
- Turkish, short, low token use. Result at most 3 points.
- One main character (leader, usually knight/tank) is played by hand; the other 3 characters (druid heal, paladin + sorcerer buff/damage) are automatic.
- 4 clients on the same PC -> file sync; the leader uses CaveBot/TargetBot while hunting, other walking is by hand.
- The server has custom spells (exeta max res, utito mage, spirit/mage/holy bless...). Features must be addable later as modules.

## Server
- Eldervale: https://eldervale.online — not reachable from the cloud network settings (HTTP 403). Rules/spell list expected from the user.
- Client write folder `%APPDATA%\Eldervale\`; the server's bot config `bot/EldervaleBot` = vBot 4.8 + small patches (inspected from the user's zip, not added to the repo):
  - `vBot/vlib.lua`: mana may arrive normalized to 0-100 ("High-stat OTX") -> if the cost is >100 the mana check is skipped. Our `P.hasMana` uses the same rule.
  - `vBot/extras.lua`: 16 vocations (voc 1/5/9/13 MS, 2/6/10/14 ED, 3/7/11/15 RP, 4/8/12/16 EK); names wizard/illusionist, priest/elementalist, nobelman/elf, barbarian/ninja. Ours: `P.ROLE_ALIAS`.
  - `vBot/main.lua` only checks the version (does not overwrite files); analyzer off; the rest is renames + CRLF.
- Our own config: `scripts/pack-config.sh <EldervaleBot> PartyBot` -> `dist/PartyBot.zip` (vBot + Party, the user's settings are kept). The client does not overwrite an existing config (`bot.lua:298`).

## Work in progress
- Repo: Nihilstein/tibia-otcv8. Setup PR (draft): https://github.com/Nihilstein/tibia-otcv8/pull/1 — CI green.
- Party Controller 5.0.0 (bot/): sync, party, follow (AUTO/STACK/LINE/CHAIN/SPREAD/STOP, floor/teleport, doors), target sync, druid heal, rule-based spells, panel. Tested in simulation; **not yet tried in the game**.
- Online update (`bot/party/updater.lua`): remote `party/manifest.json` (djb2 hash, `scripts/manifest.py`, enforced by check.sh) -> changed files -> if the hash matches, back up + write -> when the version on disk changes all clients `reload()`. Default address: `raw.githubusercontent.com/Nihilstein/tibia-otcv8/main/bot/` -> **404 because the repo is private**; waiting for the user's decision (make the repo public / separate public distribution repo). Tests: `spec/update_spec.lua`.
- Development loop: user posts an error/log -> red test -> fix -> check.sh -> PR -> merge into main -> "Update" in the game.
- Release: the user chose to make the repo public (changes the visibility themselves). PR #1 merged into main (3ded5a6). The updater reads `main/bot/`; main = release.
- User install: `%APPDATA%\Eldervale\bot\PartyBot` (with pack-config.sh; EldervaleBot is the backup).
- To verify in the game: online update (real HTTP, reload), opening doors, ladder/rope transitions, custom spell words, BotServer fallback.
- Next: loot (box/orb), NPC sync (hi -> report -> task), screen icons.

## Expected from the user (for version verification)
1. `vBot/version.txt` and `_Loader.lua` from the vBot config folder.
2. Client version: in the game print `info(g_app.getVersion() .. " " .. g_game.getClientVersion())` in the bot console and send the output.
3. A working script example (e.g. the earlier Party Controller V4.4.10) -> under `examples/`.
4. Eldervale spell list / rules (site text).
- 5.0.0-ef7ab168 (PR #5): follower enters portals (far away + behind a wall). Waiting for in-game test.
- 5.0.0-f4f51caa (PR #6): LINE trail is cut on teleport, portal instead of a long path, transition diagnostics in the panel.
- 5.0.0-277e789b (PR #7): updater address with sha (CDN 5-minute stale manifest problem).
- Verified in the game: with 277e789b portal following works (Tank -> Nihilstein); the updater updated instantly with the sha address.
- 5.0.0-489a300f (PR #8): NPC sync (70_npc): the leader's NPC conversation is repeated by followers, replies on the leader's panel. Waiting for in-game test.
- 5.0.0-7203ac0a (PR #9): Box/Orb pickup (75_pickup, Tank first, then the nearest follower), chained making-way in corridors. Waiting for in-game test.
- 5.0.0-62f81643 (PR #11): Roam (80_roam): the leader explores the map itself (learns minimap colours), goes to areas with monsters using a heat map. Off by default. Waiting for in-game test.
- 5.0.0-624fe2fc (PR #12): fix for overlapping screen icons (saved positions are reset when the icon set changes).
- 5.0.0-dd17abd1 (PR #13): Roam unlimited exploration (minimap 255 = not seen, no limit tied to the start, back-tracking penalty); stepping onto Box/Orb. Waiting for in-game test.
- 5.0.0-af71ecf5 (PR #14): Auto profile (55_book + 65_auto), NPC tab lines (console filter). Waiting for in-game test.
- 5.0.0-f5565b4c (PR #15): Eldervale !spells format (percent mana), single/area distinction from monster damage. Knight + paladin lists in spec/fixtures.
- PR #16: followers not casting spells: percent mana, custom spells without notifications counted as noeffect, loose "level" matching, exhausted spam; "waiting:" diagnostics in the panel. Waiting for in-game test.
- Druid + sorcerer !spells lists in spec/fixtures (38 spells each); Wild Growth and party spells (*mas sio) removed from auto attack.
- Fully automatic rotation (65_auto rewritten): pot/rune 8.6 ids, utamo vita (mage/druid always, pala 30%), haste for everyone, knight taunt, 1 monster single / 2+ area, buff (self/team), leader too; 60_spells and druid heal check the level from the list. Waiting for in-game test.
- Roam: walks out of the PZ towards a monster, drops an unreachable target after 8 s, goes to a far frontier without waiting (goTo maxPath). Waiting for in-game test.
- Lost follower long path (LocalPlayer:autoWalk), relog on death + return from the temple (25_revive), transition log 20. Waiting for in-game test.
- From the game screen: vocation 0 -> config role; CaveBot.isOn error wrapped in pcall; PZ exit using learned PZ squares/colour; roam continues after teleport; fewer slow macros.
- Roam: heat of a dead-monster area is cleared (no ping-pong), stuck target with doubling timeout, cancelled-attack loop, unnecessary frontier search. Waiting for in-game test.
- Mana/heal rune: one look at an unknown item in the backpack, recognises it by name and uses it (56_identify). Roam: when chasing a monster into a PZ it crosses to the other side (no in-out loop), keeps going to a target across a PZ. Waiting for in-game test.
- Attack: always the strongest (1 monster single, 2+ area, UE by radius), no waves, cooldown learned from "exhausted". Items: open-look-close backpack at login, hotkey use from a closed backpack (UH/MR). Waiting for in-game test.
- Death: the bot is cleared when the connection closes; relog via global scheduleEvent. Portal route memory (P.store.routes) + Dijkstra planner, return from the temple via portals. Roam: ~8x fewer minimap queries, 127-step limit. Follow interval 50 ms. Waiting for in-game test.
- Corridor/stairs escape (PR #26), bot intent for roam making way (PR #27), no nearby other-spawn portal for followers (PR #28).
- Whole project translated to English (code, UI, docs, specs; `PARTY_SETUP.txt`). Old Turkish saved values are migrated (BOOK_VER 5, rune kinds).
- User rule (attack/heal): strongest ready attack spell for the level is spammed (no single/area split; user will send example code for later optimization); UH below 99% hp, MR below 99% mana (lower percent first); heal spells only below 60%. Server-list spells are never turned off as "noeffect" (Eldervale: no cd packets, % mana, very high monster HP). Waiting for in-game test.
- Roam town detection: after a teleport/login, NPC in view (or login in PZ) with no monster -> town, remembered in `P.store.townZones` (radius 30); roam waits there, resumes when a monster is in view. Waiting for in-game test.
- Return from town: route plan uses known walk links + leader arrival transition (state.ent); no other-spawn portal from the temple. Waiting for in-game test.
- Left-behind follower: follows the leader's footprints (state.crumbs) when the long path search fails. Waiting for in-game test.
- Strongest spell fix (range 7, guessed-area spells cast on a target in range), UH/MR take turns, party led by someone else -> leave (20_party), AOL: empty neck -> "!aol" (58_aol, UNVERIFIED that it goes on the neck), "Follow: separated Ns" console line after 30 s. Rune bags stay open, reopened when hotkey use is refused. Stress sim (spec/stress_spec.lua, STRESS=1): 5 maps x 8 min, followers always back within 25 s. Waiting for in-game test.
- Hidden talent (76_talent): "Do you see me?" (animated/static text or talk with position) -> position shared (state.ht), every member walks to a free tile next to it and right-clicks (use) up to 8 times / until a "talent" message; done per character (P.store.talentsDone). Follow/roam wait meanwhile. "talent" server messages are logged to the console (reward text / area 0/1 counter format unknown). Waiting for in-game test.
- Hidden talent limits: never in a protection zone; the leader is never walked unless roam is on (roam off: it only uses a talent it stands next to - the user walks there); followers only within `talent.leash` 12 tiles of the leader (following first).
- Spell rule (all 4, final): ONE attack spell = the strongest usable one for the level; it is retried until it goes off, weaker spells are never cast in between (8.6 shared exhaustion; fallback only for a real cooldown > 10 s, runes when the target is out of its range). Waiting for in-game test (knight exori fury, paladin exevo judgement, mage exevo surge).
- Panel cleaned (user request): Party tab shows only version/update + Party setup. No status text, no leader buttons, no "Edit config", no "Party Controller" switch (driver macro unnamed = always on). P.log -> print (client terminal Ctrl+T, lines "[Party] ..."); P.warn still shows in the panel. New ATTACK icon (12 icons).
- Open: Farm Mode (monster death -> return; PK death -> whole party waits in the temple; design agreed, not implemented). "Problem on the way back" reported by the user: details not yet known.

## EldervaleAI channel

- Independent client code and update manifest in `eldervale-ai/`. The legacy `bot/` release is unchanged. Preserve local settings and character data. Test field walking, leader attacks, regrouping and F8 before bumping the serial.
