#!/usr/bin/env bash
# Sabit surumlu referans kaynaklari .refs/ altina indirir (API dogrulama icin, git'e girmez).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
. "$ROOT/scripts/versions.env"
mkdir -p "$ROOT/.refs"
for spec in "$REF_OTCLIENTV8" "$REF_OTCV8_DEV" "$REF_VBOT"; do
  url="${spec%@*}"; rev="${spec#*@}"; dir="$ROOT/.refs/$(basename "$url")"
  if [ "$(git -C "$dir" rev-parse HEAD 2>/dev/null)" = "$rev" ]; then continue; fi
  rm -rf "$dir"; git init -q "$dir"
  git -C "$dir" fetch -q --depth 1 "$url" "$rev" && git -C "$dir" checkout -q FETCH_HEAD
  echo "[refs] $(basename "$url") @ ${rev:0:12}"
done
