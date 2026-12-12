#!/usr/bin/env bash
# Short API search: scripts/api.sh <regex>  -> C++ binding + bot API + vBot (short output)
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; SK="$ROOT/.claude/skills/otclientv8-lua/reference"; Q="${1:?regex}"
grep -oE "\*\*[A-Za-z_]+\*\*:.*" "$SK/cpp-bindings.md" | awk -v q="$Q" -F'\\*\\*: ' '{n=split($2,a," "); for(i=1;i<=n;i++) if(a[i] ~ q) printf "%s.%s  ", $1, a[i]} END{print ""}' | sed 's/\*\*//g'
grep -rnE "^(context\.|function |[A-Za-z_.]+ = function).*$Q" "$SK/bot-src" | sed "s#$SK/bot-src/##" | cut -c1-140 | head -15
