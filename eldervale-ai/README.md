# EldervaleAI

Separate OTCv8 game_bot update channel for the four-client PvE profile. The original Party Controller release lives in `bot/` and has a different manifest.

This folder contains the shared Lua sources. It deliberately omits private profiles, party names, character data, route history, prompts and runtime files. Existing installations keep their local `party/config.json` and optional `ai/seed.json`. No GitHub token is stored inside the client.

The leader polls the release file every two minutes over HTTPS. New builds require a higher serial. It verifies the exact allowlist, SHA-256 and Lua syntax before changing any source. A local backup is saved before installation. The release marker is written last and triggers reloads on this computer. A running four-client team can resume its previous mode during a 25-second window. F8 cancels resumption. Set `ai.autoUpdate` to false in the local configuration to turn off polling.

Only enable updates if you trust the maintainers of this repository. Source digests check integrity and revision consistency, not the identity of a separate signer.

## Local objectives

The optional private `ai/expedition.json` selects a home and a sequence of observed route keys. A new expedition can learn reachable terrain and recognize portals using local game observations. Each player tracks hidden talent progress separately. NPC-directed interactions require a matching fixed object, and credit depends on server messages. Automatically detected candidates and region names stay local.

## Eldervale knowledge

The local hints use selected facts from the [Eldervale Wiki](https://eldervale.online/wiki). [Bosses](https://eldervale.online/wiki?tab=bosses) and [dungeons](https://eldervale.online/wiki?tab=dungeons) supply level checks. The [monster](https://eldervale.online/wiki?tab=monsters) and [item](https://eldervale.online/wiki?tab=items) indexes supply names. [Fishing](https://eldervale.online/wiki?tab=fishing) and [crafting](https://eldervale.online/wiki?tab=crafting) supply hints only. Client IDs and coordinates require in-game evidence. No browser, account access, or external model is needed during play. Disable hints with `ai.wikiHints=false`.

## Publishing a build

Test the four-client profile offline first. Update the Lua files under `src` with LF endings. Run `python eldervale-ai/release.py SERIAL` from the repository root, using an integer greater than the current serial. Commit the changed sources and release.json together. Avoid modifying the list of files without first shipping a compatible updater.
