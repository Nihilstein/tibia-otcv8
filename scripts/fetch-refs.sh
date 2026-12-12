#!/usr/bin/env bash
# Downloads the pinned-version reference sources into .refs/ (for API verification, not committed to git).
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
