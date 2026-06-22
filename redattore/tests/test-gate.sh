#!/usr/bin/env bash
set -u
GATE="$(dirname "$0")/../scripts/redattore-gate.sh"
F="$(dirname "$0")/fixtures"
pass=0; fail=0
expect() { # $1=desc $2=substr-of-output $3=file $4=stage
  out="$(bash "$GATE" "$F/$3" "$4" 200 1500 2>&1)"
  if printf '%s' "$out" | grep -q "$2"; then pass=$((pass+1)); else echo "FAIL: $1 → got: $out"; fail=$((fail+1)); fi
}
expect "good passes structure" "PASS" good.md structure
expect "short fails length"    "FAIL:length" short.md structure
expect "slop is caught"        "FAIL:slop"   slop.md slop
expect "good passes geo"       "PASS"        good.md geo
echo "pass=$pass fail=$fail"; [ "$fail" -eq 0 ]
