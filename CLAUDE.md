@AGENTS.md

## Claude Code specific
- Skills (`.claude/skills/`): `caveman` (short replies; write in Turkish), `otclientv8-lua` (sandbox rules + API reference), `claudeception` (save a verified reusable solution).
- Hooks (`.claude/settings.json`): at the start of a cloud session `scripts/hooks/session-start.sh` installs the tools; Bash commands are shortened with `rtk` (`scripts/hooks/rtk-hook.sh`, no-op if rtk is missing).
- At the start of a session read `docs/PROGRESS.md` and `docs/LESSONS.md`.
