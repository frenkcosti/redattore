#!/usr/bin/env bash
# Guard must ALLOW writes under drafts/ or ~/.claude/redattore/, BLOCK everything else.
set -u
G="$(dirname "$0")/../scripts/redattore-guard.sh"
pass=0; fail=0
check() { # $1=desc $2=expected_exit $3=json
  echo "$3" | bash "$G" >/dev/null 2>&1; got=$?
  if [ "$got" -eq "$2" ]; then pass=$((pass+1)); else echo "FAIL: $1 (exit $got, want $2)"; fail=$((fail+1)); fi
}
check "allow drafts/"        0 '{"tool_name":"Write","tool_input":{"file_path":"drafts/x.md"}}'
check "allow abs drafts/"    0 '{"tool_name":"Edit","tool_input":{"file_path":"/Users/frank/Developer/cdc-law/drafts/y.md"}}'
check "allow ~/.claude/redattore" 0 '{"tool_name":"Write","tool_input":{"file_path":"/Users/frank/.claude/redattore/kitchenclub.it/drafts/z.md"}}'
check "block src/"           2 '{"tool_name":"Write","tool_input":{"file_path":"src/data/articles.js"}}'
check "block repo root file" 2 '{"tool_name":"Write","tool_input":{"file_path":"/Users/frank/Developer/cdc-law/articles.js"}}'
check "allow .redattore.md"  0 '{"tool_name":"Write","tool_input":{"file_path":"/Users/frank/Developer/cdc-law/.redattore.md"}}'
echo "pass=$pass fail=$fail"; [ "$fail" -eq 0 ]
