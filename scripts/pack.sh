#!/usr/bin/env bash
# Zip to copy into the game: dist/party_controller.zip (bot/ contents; without sync and config.json)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; mkdir -p "$ROOT/dist"
cd "$ROOT/bot" && rm -f "$ROOT/dist/party_controller.zip" && zip -qr "$ROOT/dist/party_controller.zip" . -x 'party/sync/*' 'party/config.json' 'party/backup/*' 'party/update.lock' 'party/update_hold.json' 'party/update.json'
echo "dist/party_controller.zip"
