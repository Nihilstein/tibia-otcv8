#!/usr/bin/env python3
"""bot/party/manifest.json uret/kontrol et (online guncelleme icin).

Kullanim: scripts/manifest.py          -> guncel degilse cikis 1 (check.sh)
          scripts/manifest.py --write  -> yaz
Hash: djb2 32 bit, bot/party/updater.lua U.hash ile ayni.
Surum: core.lua P.version + "-" + tum dosya hash'lerinin ozeti (her degisiklikte degisir).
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
        print("bot/party/manifest.json guncel degil -> scripts/check.sh --fix")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
