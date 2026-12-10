#!/usr/bin/env bash
# Kendi bot config klasorumuz: sunucunun vBot config'i (or. EldervaleBot) + Party Controller -> dist/<Ad>.zip
# Kullanim: scripts/pack-config.sh <sunucu-config-klasoru> [Ad]   (Ad varsayilan: PartyBot)
# Sunucu dosyalari depoya girmez; sadece kullanicinin kendi kopyasindan paket uretilir.
# Oyunda: zip'i %APPDATA%\<istemci>\bot\ icine ac -> her karakterde Bot > config listesinden <Ad> sec.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${1:?sunucu config klasoru (icinde _Loader.lua olan)}"
NAME="${2:-PartyBot}"
[ -f "$SRC/_Loader.lua" ] || { echo "vBot config degil (\_Loader.lua yok): $SRC"; exit 1; }

tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
dst="$tmp/$NAME"; mkdir -p "$dst"
cp -r "$SRC"/. "$dst"/
# eski Party kurulumu -> depodaki guncel surum (kullanicinin party/config.json'u korunur)
rm -rf "$dst/party_controller.lua" "$dst/party" "$dst/PARTY_KURULUM.txt"
cp -r "$ROOT/bot"/. "$dst"/
rm -rf "$dst/party/config.json" "$dst/party/sync" "$dst/party/backup" "$dst/party/update.lock" "$dst/party/update_hold.json"
if [ -f "$SRC/party/config.json" ]; then cp "$SRC/party/config.json" "$dst/party/config.json"; fi

mkdir -p "$ROOT/dist"; rm -f "$ROOT/dist/$NAME.zip"
(cd "$tmp" && zip -qr "$ROOT/dist/$NAME.zip" "$NAME")
echo "dist/$NAME.zip ($(find "$dst" -type f | wc -l) dosya)"
