#!/usr/bin/env bash
# Install the tools at the start of a cloud session (idempotent, ~1 s if already installed). Does not run locally.
[ "${CLAUDE_CODE_REMOTE:-}" = "true" ] || exit 0
cd "${CLAUDE_PROJECT_DIR:-$(dirname "$0")/../..}" || exit 0
scripts/setup-cloud.sh --quiet >/tmp/otc-setup.log 2>&1 || echo "otc setup failed: /tmp/otc-setup.log"
scripts/fetch-refs.sh >>/tmp/otc-setup.log 2>&1 || true
exit 0
