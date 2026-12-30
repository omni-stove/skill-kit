#!/usr/bin/env bash
# PreToolUse hook: when a file in one of this repo's skills is about to be written/edited,
# inject the rules for writing a skill. Takes the hook input JSON on stdin; prints
# additionalContext JSON, or nothing for any other path.
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
rules_file="$root/.claude/skills/create-skill/refs/skill-rules.md"

path="$(jq -r '.tool_input.file_path // empty' 2>/dev/null || true)"
case "$path" in
  "$root"/*skills/*/*) ;;
  *) exit 0 ;;
esac
[ -f "$rules_file" ] || exit 0

jq -n --rawfile ctx "$rules_file" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    additionalContext: $ctx
  }
}'
