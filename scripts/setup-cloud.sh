#!/usr/bin/env bash
# Tek komut kurulum (idempotent): Lua 5.1/LuaJIT, busted, luacheck, LuaLS, StyLua, rtk.
# Kullanim: scripts/setup-cloud.sh [--quiet]   (Linux x86_64, Ubuntu 24.04 / GitHub Actions)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=versions.env
. "$ROOT/scripts/versions.env"
QUIET=0; [ "${1:-}" = "--quiet" ] && QUIET=1
log() { [ "$QUIET" = 1 ] || echo "[setup] $*"; }
SUDO=""; [ "$(id -u)" = 0 ] || SUDO="sudo"
TOOLS="${OTC_TOOLS_DIR:-$HOME/.cache/otc-tools}"
BIN="/usr/local/bin"; [ -w "$BIN" ] || [ -n "$SUDO" ] || BIN="$HOME/.local/bin"
mkdir -p "$TOOLS"

# 1) apt paketleri (surum sabit; eksikse kur)
need_apt=0
for p in $APT_PACKAGES; do
  name="${p%%=*}"; want="${p#*=}"
  have="$(dpkg-query -W -f='${Version}' "$name" 2>/dev/null || true)"
  if [ -z "$have" ] || { [ "$want" != "$name" ] && [ "$have" != "$want" ]; }; then need_apt=1; fi
done
if [ "$need_apt" = 1 ]; then
  log "apt: $APT_PACKAGES"
  $SUDO apt-get update -qq >/dev/null
  # shellcheck disable=SC2086
  DEBIAN_FRONTEND=noninteractive $SUDO apt-get install -y -qq --allow-downgrades $APT_PACKAGES >/dev/null
fi

fetch() { # url dosya sha256
  if [ -f "$2" ] && echo "$3  $2" | sha256sum -c --status; then return 0; fi
  curl -fsSL --retry 3 -o "$2.part" "$1"
  echo "$3  $2.part" | sha256sum -c --status || { echo "[setup] SHA256 uyusmuyor: $1" >&2; rm -f "$2.part"; exit 1; }
  mv "$2.part" "$2"
}
link() { $SUDO mkdir -p "$BIN"; $SUDO ln -sf "$1" "$BIN/$2"; }

# 2) LuaLS
D="$TOOLS/luals-$LUALS_VERSION"
if [ ! -x "$D/bin/lua-language-server" ]; then
  log "LuaLS $LUALS_VERSION"
  fetch "https://github.com/LuaLS/lua-language-server/releases/download/$LUALS_VERSION/lua-language-server-$LUALS_VERSION-linux-x64.tar.gz" "$TOOLS/luals.tgz" "$LUALS_SHA256"
  mkdir -p "$D" && tar xzf "$TOOLS/luals.tgz" -C "$D"
fi
link "$D/bin/lua-language-server" lua-language-server

# 3) StyLua
D="$TOOLS/stylua-$STYLUA_VERSION"
if [ ! -x "$D/stylua" ]; then
  log "StyLua $STYLUA_VERSION"
  fetch "https://github.com/JohnnyMorganz/StyLua/releases/download/v$STYLUA_VERSION/stylua-linux-x86_64.zip" "$TOOLS/stylua.zip" "$STYLUA_SHA256"
  mkdir -p "$D" && unzip -qo "$TOOLS/stylua.zip" -d "$D" && chmod +x "$D/stylua"
fi
link "$D/stylua" stylua

# 4) rtk (OSS surumu: hook + filtreler, telemetri varsayilan kapali)
D="$TOOLS/rtk-$RTK_VERSION"
if [ ! -x "$D/rtk" ]; then
  log "rtk $RTK_VERSION"
  fetch "https://github.com/rtk-ai/rtk/releases/download/v$RTK_VERSION/rtk-oss-x86_64-unknown-linux-musl.tar.gz" "$TOOLS/rtk.tgz" "$RTK_SHA256"
  mkdir -p "$D" && tar xzf "$TOOLS/rtk.tgz" -C "$D"
fi
link "$D/rtk" rtk

# 5) dogrula
command -v lua-language-server stylua rtk busted luacheck luajit lua5.1 >/dev/null
log "hazir: LuaLS $LUALS_VERSION, StyLua $(stylua --version | awk '{print $2}'), rtk $(rtk --version | awk '{print $2}'), busted $(busted --version), $(lua5.1 -v 2>&1 | awk '{print $1, $2}')"
