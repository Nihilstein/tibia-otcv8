#!/usr/bin/env bash
# Our own bot config folder: the server's vBot config (e.g. EldervaleBot) + Party Controller -> dist/<Name>.zip
# Usage: scripts/pack-config.sh <server-config-folder> [Name]   (Name default: PartyBot)
# Server files never go into the repo; the package is built only from the user's own copy.
# In the game: extract the zip into %APPDATA%\<client>\bot\ -> on every character pick <Name> from Bot > config list.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${1:?server config folder (the one containing _Loader.lua)}"
NAME="${2:-PartyBot}"
[ -f "$SRC/_Loader.lua" ] || { echo "not a vBot config (no \_Loader.lua): $SRC"; exit 1; }

tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
dst="$tmp/$NAME"; mkdir -p "$dst"
cp -r "$SRC"/. "$dst"/
# old Party install -> current version from the repo (the user's party/config.json is kept)
rm -rf "$dst/party_controller.lua" "$dst/party" "$dst/PARTY_KURULUM.txt" "$dst/PARTY_SETUP.txt"
cp -r "$ROOT/bot"/. "$dst"/
rm -rf "$dst/party/config.json" "$dst/party/sync" "$dst/party/backup" "$dst/party/update.lock" "$dst/party/update_hold.json"
if [ -f "$SRC/party/config.json" ]; then cp "$SRC/party/config.json" "$dst/party/config.json"; fi

mkdir -p "$ROOT/dist"; rm -f "$ROOT/dist/$NAME.zip"
(cd "$tmp" && zip -qr "$ROOT/dist/$NAME.zip" "$NAME")
echo "dist/$NAME.zip ($(find "$dst" -type f | wc -l) files)"
