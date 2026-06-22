#!/usr/bin/env bash
# PreToolUse guard for Write/Edit. Reads hook JSON on stdin.
# Exit 0 = allow. Exit 2 = block (Claude Code treats non-zero PreToolUse as deny).
set -u
input="$(cat)"
path="$(printf '%s' "$input" | sed -n 's/.*"file_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
[ -z "$path" ] && exit 0   # not a path-bearing call; don't interfere
case "$path" in
  *.redattore.md) exit 0 ;;                        # config files OK anywhere
  */drafts/*|drafts/*) exit 0 ;;                   # draft artifacts OK
  */.claude/redattore/*) exit 0 ;;                 # global redattore store OK
  *) echo "redattore-guard: refusing write outside drafts/ : $path" >&2; exit 2 ;;
esac
