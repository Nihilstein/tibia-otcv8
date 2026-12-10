#!/usr/bin/env python3
"""OTCv8 bot sandbox icin LuaLS ---@meta tanimlarini uretir -> types/otcv8.lua

Kaynaklar (depoda, sabit surumden cikarilmis):
  .claude/skills/otclientv8-lua/reference/cpp-bindings.md   (otcv8-dev luafunctions_client.cpp + framework)
  .claude/skills/otclientv8-lua/reference/bot-src/*.lua      (otclientv8 modules/game_bot, vBot vlib)
Kullanim: python3 scripts/gen-types.py
"""
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent
REF = ROOT / ".claude/skills/otclientv8-lua/reference"
OUT = ROOT / "types/otcv8.lua"

PARENTS = {
    "Creature": "Thing", "Item": "Thing", "Effect": "Thing", "Missile": "Thing",
    "StaticText": "Thing", "AnimatedText": "Thing", "Player": "Creature",
    "Npc": "Creature", "Monster": "Creature", "LocalPlayer": "Player",
}
SANDBOX_TABLES = ["UI", "NPC", "Config", "BotServer", "CaveBot", "TargetBot", "vBot", "storage", "modules", "json", "base64", "HTTP"]
LUA_KEYWORDS = {"end", "function", "local", "nil", "and", "or", "not", "repeat", "until", "then", "do", "in"}


def fn(name, params):
    """Tum parametreler istege bagli (bot API'si cogunlukla eksik argumanla cagrilir)."""
    ps = [p.strip() for p in params.split(",") if p.strip()]
    doc = "".join(f"---@param {p} any\n" if p == "..." else f"---@param {p}? any\n" for p in ps)
    return f"{doc}---@return any\nfunction {name}({', '.join(ps)}) end"


def exposed_singletons():
    """Sandbox'a verilen g_* (executor.lua: context.g_x = g_x). Digerleri (g_clock, g_app...) bot icinde nil."""
    ex = (REF / "bot-src" / "executor.lua").read_text()
    names = set(re.findall(r"^\s*context\.(g_\w+)\s*=", ex, re.M))
    # g_platform sadece openUrl/openDir ile kismi tablo
    m = re.search(r"context\.g_platform\s*=\s*\{(.*?)\}", ex, re.S)
    partial = {"g_platform": re.findall(r"(\w+)\s*=", m.group(1))} if m else {}
    return names, partial


def main():
    exposed, partial = exposed_singletons()
    out = ["---@meta", "-- OTOMATIK URETILDI: scripts/gen-types.py (elle duzenleme). Kaynak surumleri: docs/API_NOTES.md", ""]
    # C++ bindings
    text = (REF / "cpp-bindings.md").read_text()
    for name, methods in re.findall(r"\*\*(\w+)\*\*: (.*)", text):
        methods = [m for m in methods.split() if m not in LUA_KEYWORDS]
        if name.startswith("g_"):
            if name not in exposed:
                continue  # sandbox'ta yok -> kullanilirsa undefined-global
            methods = partial.get(name, methods)
            out.append(f"---@class {name}")
            out.append(f"{name} = {{}}")
            out += [f"---@return any\nfunction {name}.{m}(...) end" for m in methods]
        else:
            parent = PARENTS.get(name)
            out.append(f"---@class {name}" + (f" : {parent}" if parent else ""))
            out.append(f"{name} = {{}}")
            out += [f"---@return any\nfunction {name}:{m}(...) end" for m in methods]
            if name in ("Item", "Creature"):
                out.append(f"function {name}.create(...) end")
        out.append("")

    declared = set(re.findall(r"\*\*(\w+)\*\*:", text))
    for name, parent in PARENTS.items():
        if name not in declared:
            out += [f"---@class {name} : {parent}", f"{name} = {{}}", ""]

    # bot sandbox (context.*) + vBot
    seen = set()
    funcs, values = [], []
    for f in sorted((REF / "bot-src").glob("*.lua")):
        for line in f.read_text(errors="ignore").splitlines():
            m = re.match(r"^\s*(?:context\.)?((?:UI|NPC|Config|BotServer)\.\w+|\w+)\s*=\s*function\s*\(([^)]*)\)", line)
            if m and (line.lstrip().startswith("context.") or "." in m.group(1)):
                if m.group(1) not in seen:
                    seen.add(m.group(1))
                    funcs.append(fn(m.group(1), m.group(2)))
                continue
            m = re.match(r"^function ([A-Za-z_]\w*(?:\.\w+)?)\s*\(([^)]*)\)", line)
            if m and f.name.startswith("vBot") and m.group(1) not in seen:
                seen.add(m.group(1))
                funcs.append(fn(m.group(1), m.group(2)))
                continue
            m = re.match(r"^\s*context\.(\w+)\s*=\s*[^=f]", line)
            if m and m.group(1) not in seen and not m.group(1).startswith("_"):
                seen.add(m.group(1))
                values.append(m.group(1))
    out.append("-- bot sandbox degerleri")
    for t in SANDBOX_TABLES:
        out.append(f"---@type table\n{t} = {{}}")
    classes = declared | set(PARENTS)
    for v in values:
        # g_game, Creature ... zaten sinif olarak tanimli: 'any' ile ezme (yoksa yanlis API adi yakalanmaz)
        if v not in SANDBOX_TABLES and v not in classes and not v.startswith("g_"):
            out.append(f"---@type any\n{v} = nil")
    out += ["---@type integer", "now = 0", "---@type LocalPlayer", "player = nil", "---@type string", "configDir = ''", ""]
    out.append("-- bot sandbox fonksiyonlari (game_bot/functions, vBot vlib)")
    out += funcs
    OUT.write_text("\n".join(out) + "\n")

    # luacheck: g_* singletonlari icin alan listesi (yanlis API adi -> uyari)
    rc = ROOT / ".luacheckrc"
    singles = re.findall(r"\*\*(g_\w+)\*\*: (.*)", text)
    block = ["-- BEGIN OTCV8 READ_GLOBALS (scripts/gen-types.py uretir)", "read_globals = {"]
    for name, methods in singles:
        if name not in exposed:
            continue
        fields = ", ".join(f'"{m}"' for m in partial.get(name, methods.split()))
        block.append(f"  {name} = {{ fields = {{ {fields} }} }},")
    block.append("}")
    # bot/ icin std: Lua'dan sadece executor'un context'e koyduklari (next/unpack/select/rawget... YOK)
    ex = (REF / "bot-src" / "executor.lua").read_text()
    ctx_names = set(re.findall(r"^\s*context\.(\w+)\s*=", ex, re.M))
    lua_std = {"assert", "collectgarbage", "dofile", "error", "gcinfo", "getfenv", "getmetatable", "ipairs", "load",
               "loadfile", "loadstring", "module", "next", "pairs", "pcall", "print", "rawequal", "rawget", "rawset",
               "require", "select", "setfenv", "setmetatable", "tonumber", "tostring", "type", "unpack", "xpcall",
               "bit", "bit32", "math", "string", "table", "coroutine", "io", "debug", "package", "jit", "ffi", "_G"}
    base = sorted((ctx_names & lua_std) - {"os"})
    m = re.search(r"context\.os\s*=\s*\{(.*?)\}", ex, re.S)
    osf = re.findall(r"(\w+)\s*=", m.group(1)) if m else []
    block.append("stds.otcv8_sandbox = { read_globals = { " + ", ".join(f'"{n}"' for n in base)
                 + ", os = { fields = { " + ", ".join(f'"{n}"' for n in osf) + " } } } }")
    block.append('files["bot"].std = "otcv8_sandbox"')
    block.append("-- END OTCV8 READ_GLOBALS")
    cur = rc.read_text()
    a, b = cur.index("-- BEGIN OTCV8 READ_GLOBALS"), cur.index("-- END OTCV8 READ_GLOBALS") + len("-- END OTCV8 READ_GLOBALS")
    rc.write_text(cur[:a] + "\n".join(block) + cur[b:])
    print(f"{OUT.relative_to(ROOT)}: {len(funcs)} fonksiyon, {len(values)} deger")


if __name__ == "__main__":
    main()
