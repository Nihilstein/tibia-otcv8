#!/usr/bin/env bash
# Claude Code PreToolUse(Bash): if rtk is installed, rewrites the command into a short-output rtk command; otherwise does nothing.
command -v rtk >/dev/null 2>&1 || exit 0
exec rtk hook claude
