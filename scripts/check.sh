#!/usr/bin/env bash
# Tek komut kontrol: StyLua (bicim) + manifest + luacheck (sandbox globalleri) + LuaLS (statik/API) + busted (davranis).
# Kullanim: scripts/check.sh [--fix]   (--fix: StyLua ile bicimlendir)
# Cikti kisa: her adim tek satir; hata varsa sadece ilgili satirlar.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
export OTC_ROOT="$ROOT"
LUA_DIRS=(bot spec scripts)
fail=0
step() { printf '%-8s %s\n' "$1" "$2"; }

for t in stylua luacheck lua-language-server busted; do
  command -v "$t" >/dev/null || { echo "eksik arac: $t -> once scripts/setup-cloud.sh"; exit 2; }
done

# 1) StyLua
if [ "${1:-}" = "--fix" ]; then stylua "${LUA_DIRS[@]}"; fi
if out=$(stylua --check "${LUA_DIRS[@]}" 2>&1); then step stylua OK; else
  step stylua "FAIL ($(echo "$out" | grep -c '^Diff in') dosya) -> scripts/check.sh --fix"; echo "$out" | grep '^Diff in'; fail=1; fi

# 1b) online guncelleme manifest'i (bot/ degisince surum + hash'ler)
if [ "${1:-}" = "--fix" ]; then python3 scripts/manifest.py --write >/dev/null; fi
if out=$(python3 scripts/manifest.py 2>&1); then step manifest OK; else step manifest "FAIL: $out"; fail=1; fi

# 2) luacheck
out=$(luacheck --no-color --codes -q "${LUA_DIRS[@]}" 2>&1); rc=$?
if [ $rc -eq 0 ]; then step luacheck OK; else
  step luacheck FAIL; echo "$out" | grep -E '^\s+\S+:[0-9]+:[0-9]+' | sed 's/^ *//' | head -30; fail=1; fi

# 3) LuaLS (types/otcv8.lua ile: bilinmeyen OTCv8 API'si = undefined-field/global)
log=$(mktemp -d)
out=$(lua-language-server --check="$ROOT" --configpath="$ROOT/.luarc.json" --checklevel=Warning --logpath="$log" 2>&1 | tr '\r' '\n' | sed 's/\x1b\[[0-9;]*m//g'); rc=$?
if [ $rc -eq 0 ] && echo "$out" | grep -q "no problems found"; then step luals OK; else
  step luals FAIL; echo "$out" | grep -E '^\S+\.lua:[0-9]+' | head -30; fail=1; fi
rm -rf "$log"

# 4) busted (sahte OTCv8 sandbox + sahte saat)
out=$(busted -o TAP 2>&1); rc=$?
pass=$(echo "$out" | grep -c '^ok '); bad=$(echo "$out" | grep -c '^not ok ')
if [ $rc -eq 0 ]; then step busted "OK ($pass test)"; else
  step busted "FAIL ($bad/$((pass + bad)))"; echo "$out" | grep -A8 '^not ok ' | head -60; fail=1; fi

[ $fail -eq 0 ] && echo "CHECK OK" || echo "CHECK FAIL"
exit $fail
