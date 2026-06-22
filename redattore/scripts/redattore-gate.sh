#!/usr/bin/env bash
# Deterministic quality gate. Usage: redattore-gate.sh <file> <stage> [min_words] [max_words]
# Prints PASS or FAIL:<reason>. Exit 0 on PASS, 1 on FAIL.
set -u
file="${1:?work file}"; stage="${2:?stage}"; minw="${3:-750}"; maxw="${4:-1500}"
[ -f "$file" ] || { echo "FAIL:nofile"; exit 1; }
body="$(cat "$file")"

fail() { echo "FAIL:$1"; exit 1; }

# --- slop pre-grep (Italian + EN tells) ---
if printf '%s' "$body" | grep -qiE 'in conclusione|è importante notare|nel mondo di oggi|in today.?s world|it.?s worth noting|in summary,'; then
  fail "slop"
fi

case "$stage" in
  structure|geo)
    words=$(printf '%s' "$body" | wc -w | tr -d ' ')
    [ "$words" -lt "$minw" ] && fail "length(words=$words<$minw)"
    [ "$words" -gt "$maxw" ] && fail "length(words=$words>$maxw)"
    h1=$(printf '%s\n' "$body" | grep -cE '^# ')
    h2=$(printf '%s\n' "$body" | grep -cE '^## ')
    [ "$h1" -ne 1 ] && fail "h1count=$h1"
    [ "$h2" -lt 3 ] && fail "h2count=$h2"
    ;;
esac

if [ "$stage" = "geo" ]; then
  faq=$(printf '%s\n' "$body" | awk '/^## (FAQ|Domande frequenti)/{f=1;next} /^## /{f=0} f&&/^### /{c++} END{print c+0}')
  [ "$faq" -lt 4 ] && fail "faq=$faq<4"
  defs=$(printf '%s\n' "$body" | grep -cE '^\*\*[^*]+\*\*[: ]')
  [ "$defs" -lt 3 ] && fail "definitions=$defs<3"
fi

if [ "$stage" = "package" ]; then
  # JSON-LD blocks must parse
  if printf '%s' "$body" | grep -q '```json'; then
    printf '%s' "$body" | awk '/```json/{f=1;next} /```/{f=0} f' | python3 -c 'import sys,json; [json.loads(b) for b in sys.stdin.read().split("\n\n") if b.strip()]' 2>/dev/null || fail "jsonld-parse"
  fi
fi

echo "PASS"
