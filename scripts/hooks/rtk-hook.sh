#!/usr/bin/env bash
# Claude Code PreToolUse(Bash): rtk varsa komutu kisa ciktili rtk komutuna cevirir; yoksa dokunmaz.
command -v rtk >/dev/null 2>&1 || exit 0
exec rtk hook claude
