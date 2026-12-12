# AGENTS.md — OTClientV8 / vBot Lua development rules (for all agents)

## Communication
- Reply to the user in Turkish, briefly. Result first. Final message at most 3 points: **what changed**, **which test passed**, **blocker** (if any).
- Do not paste long terminal output; `rtk` (automatic via hook) and `scripts/check.sh` give short output.
- Before claiming something, read the relevant file and the error line.

## Commands
- Setup (new cloud session, idempotent): `scripts/setup-cloud.sh`
- All checks: `scripts/check.sh` (StyLua + luacheck + LuaLS + busted). Fix formatting: `scripts/check.sh --fix`
- Reference sources: `scripts/fetch-refs.sh` -> `.refs/` (pinned commits in `scripts/versions.env`)
- Search API: `scripts/api.sh <regex>` · Verify API: `python3 scripts/verify-api.py --write`
- Regenerate type definitions (when references change): `python3 scripts/gen-types.py`
- Game package: `scripts/pack.sh` -> `dist/party_controller.zip`; full config: `scripts/pack-config.sh <server-config> [Name]`

## Target version
- Client: OTClientV8 + vBot. Source versions and verified APIs: `docs/API_NOTES.md`.
- Before using a new game function, verify it in `.refs/` (same version) or in a working example script; once found, update the `docs/API_NOTES.md` table with `verify-api.py --write`. If it cannot be verified, write `-- UNVERIFIED` in the code and have the user test it in the game.
- User's server: Eldervale (https://eldervale.online). Server-specific spell/rule information: `docs/PROGRESS.md` > Server.

## When Lua error output arrives
1. Search `docs/LESSONS.md` for the same symptom; if it is there, apply the fix from there.
2. Find and read the file:line. If possible, show the bug **first with a red busted test** (`spec/`).
3. Fix it, run `scripts/check.sh` (must be green).
4. If it is a reusable fix, add it to `docs/LESSONS.md`: symptom / cause / fix / test.
5. Tell the user clearly what needs to be tried in the game (the simulation is not the real client).

## Test rules
- Everything timing-dependent uses the fake clock: `spec/support/fake_otc.lua` (`W:run(ms)`), no real waiting.
- Where relevant, test these cases: player not loaded yet (`loggedIn=false`), the same event twice, wait time / cooldown.
- Bot sandbox rules (no metatable, macro >= 50 ms, callbacks wrapped in pcall, `storage` JSON only): `.claude/skills/otclientv8-lua/SKILL.md`.

## Code layout
- `bot/` is copied as-is into the game's `bot/<config>/` folder. `bot/party_controller.lua` is the loader; `bot/party/core.lua`; features in `bot/party/modules/NN_name.lua` (loaded alphabetically, new feature = new file).
- `spec/` busted tests, `types/otcv8.lua` generated LuaLS definitions (do not edit by hand).

## Memory
- Work in progress, user preferences, server info: `docs/PROGRESS.md` (update at the end of every session).
- Verified fixes: `docs/LESSONS.md`. For general/reusable knowledge, the `claudeception` skill.
