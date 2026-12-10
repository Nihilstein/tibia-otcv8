#!/usr/bin/env bash
# Oyuna kopyalanacak zip: dist/party_controller.zip (bot/ icerigi; sync ve config.json haric)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; mkdir -p "$ROOT/dist"
cd "$ROOT/bot" && rm -f "$ROOT/dist/party_controller.zip" && zip -qr "$ROOT/dist/party_controller.zip" . -x 'party/sync/*' 'party/config.json'
echo "dist/party_controller.zip"
