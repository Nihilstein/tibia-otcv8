#!/usr/bin/env bash
# Bulut oturumu basinda araclari kur (idempotent, kuruluysa ~1 sn). Yerelde calismaz.
[ "${CLAUDE_CODE_REMOTE:-}" = "true" ] || exit 0
cd "${CLAUDE_PROJECT_DIR:-$(dirname "$0")/../..}" || exit 0
scripts/setup-cloud.sh --quiet >/tmp/otc-setup.log 2>&1 || echo "otc setup basarisiz: /tmp/otc-setup.log"
scripts/fetch-refs.sh >>/tmp/otc-setup.log 2>&1 || true
exit 0
