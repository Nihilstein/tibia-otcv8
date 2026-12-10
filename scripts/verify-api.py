#!/usr/bin/env python3
"""bot/ icinde kullanilan OTCv8 API'lerini sabit surumlu kaynakta bulur -> docs/API_NOTES.md tablosu.
Once: scripts/fetch-refs.sh.  Kullanim: python3 scripts/verify-api.py [--write]"""
import pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
REFS = ROOT / ".refs"
CPP = [REFS / "otcv8-dev/src/client/luafunctions_client.cpp", REFS / "otcv8-dev/src/framework/luafunctions.cpp"]
BOT = sorted((REFS / "otclientv8/modules/game_bot").rglob("*.lua")) + sorted((REFS / "vBot/vBot").glob("*.lua"))
GAMELIB = sorted((REFS / "otclientv8/modules/gamelib").glob("*.lua"))

def find(patterns, files):
    for f in files:
        for i, line in enumerate(f.read_text(errors="ignore").splitlines(), 1):
            if any(re.search(p, line) for p in patterns):
                return f"{f.relative_to(REFS)}:{i}"
    return None

def main():
    code = "\n".join(p.read_text() for p in sorted((ROOT / "bot").rglob("*.lua")))
    code = re.sub(r"--[^\n]*", "", code)
    rows, missing = [], []
    singles = sorted(set(re.findall(r"\b(g_\w+)\.(\w+)\(", code)))
    for cls, m in singles:
        loc = find([rf'bindSingletonFunction\("{cls}",\s*"{m}"'], CPP)
        rows.append((f"{cls}.{m}", loc)); loc or missing.append(f"{cls}.{m}")
    methods = sorted(set(re.findall(r":(\w+)\(", code)) - {"gsub", "find", "lower", "sub", "upper", "len", "format", "match", "split", "byte"})
    for m in methods:
        loc = find([rf'bindClassMemberFunction<\w+>\("{m}"'], CPP) or find([rf"function \w+:{m}\("], BOT + GAMELIB)
        rows.append((f":{m}", loc)); loc or missing.append(f":{m}")
    ctx = ["macro", "hotkey", "schedule", "onPlayerPositionChange", "onCreaturePositionChange", "onCreatureHealthPercentChange",
           "onTextMessage", "onTalk", "onUse", "onUseWith", "onTurn", "findPath", "findItem", "getPlayerByName", "walk", "say",
           "isInPz", "isInFight", "setDefaultTab", "storage", "configDir", "info", "warn", "dofile", "reload", "HTTP", "onKeyDown", "onKeyPress", "addIcon"]
    for name in ctx:
        if re.search(rf"\b{name}\b", code):
            loc = find([rf"context\.{name}\s*="], BOT)
            rows.append((name, loc)); loc or missing.append(name)
    for t in ["UI.Label", "UI.Button", "UI.Separator", "UI.MultilineEditorWindow", "BotServer.init", "BotServer.listen", "BotServer.send", "CaveBot.setOff", "TargetBot.setOff", "modules.game_cooldown.isGroupCooldownIconActive", "HTTP.get", "modules.game_console.isChatEnabled"]:
        if t in code:
            obj, m = t.rsplit(".", 1)
            loc = find([rf"{re.escape(obj)}\.{m}\s*=\s*function", rf"^function {m}\(", rf"^function {re.escape(obj)}\.{m}\("], BOT + [REFS / "otclientv8/modules/corelib/http.lua", REFS / "otclientv8/modules/game_console/console.lua"] + sorted((REFS / "otclientv8/modules/game_cooldown").glob("*.lua")) + sorted((REFS / "vBot").rglob("*.lua")))
            rows.append((t, loc)); loc or missing.append(t)
    table = "\n".join(f"| `{n}` | {('`' + l + '`') if l else '**BULUNAMADI**'} |" for n, l in rows)
    if "--write" in sys.argv:
        p = ROOT / "docs/API_NOTES.md"
        s = p.read_text()
        start, end = s.index("<!-- API-TABLE -->"), s.index("<!-- /API-TABLE -->")
        p.write_text(s[:start] + "<!-- API-TABLE -->\n| API | Kaynak (dosya:satir) |\n|---|---|\n" + table + "\n" + s[end:])
    print(f"{len(rows)} API, {len(missing)} bulunamadi" + (": " + ", ".join(missing) if missing else ""))
    sys.exit(1 if missing else 0)

if __name__ == "__main__":
    main()
