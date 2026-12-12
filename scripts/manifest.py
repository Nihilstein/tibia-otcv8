#!/usr/bin/env python3
"""Generate/check bot/party/manifest.json (for the online update).

Usage: scripts/manifest.py          -> exit 1 if not up to date (check.sh)
       scripts/manifest.py --write  -> write
Hash: djb2 32 bit, same as U.hash in bot/party/updater.lua.
Version: core.lua P.version + "-" + digest of all file hashes (changes on every change).
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
BOT = ROOT / "bot"
OUT = BOT / "party" / "manifest.json"
EXTS = {".lua", ".otui", ".txt"}
SKIP_DIRS = ("party/sync/", "party/backup/")


def djb2(data: bytes) -> int:
    h = 5381
    for b in data:
        h = (h * 33 + b) % 4294967296
    return h


def build() -> str:
    files = {}
    for p in sorted(BOT.rglob("*")):
        rel = p.relative_to(BOT).as_posix()
        if not p.is_file() or p.suffix not in EXTS or rel.startswith(SKIP_DIRS):
            continue
        data = p.read_bytes()
        files[rel] = {"h": djb2(data), "n": len(data)}
    m = re.search(r'P\.version\s*=\s*"([^"]+)"', (BOT / "party" / "core.lua").read_text())
    base = m.group(1) if m else "0"
    digest = djb2("".join(f"{k}:{v['h']}:{v['n']}\n" for k, v in files.items()).encode())
    return json.dumps({"version": f"{base}-{digest:08x}", "files": files}, indent=1, sort_keys=True) + "\n"


def main() -> int:
    want = build()
    if "--write" in sys.argv:
        OUT.write_text(want)
        print(json.loads(want)["version"])
        return 0
    have = OUT.read_text() if OUT.exists() else ""
    if have != want:
        print("bot/party/manifest.json is not up to date -> scripts/check.sh --fix")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
