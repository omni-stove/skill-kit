#!/bin/sh
# Usage: refs.sh <story file>
# Prints the rules to check by, author-rules.md (when it exists), then the lines of the
# story file the narration guard calls to judge.
set -eu
[ $# -eq 1 ] || { echo "usage: refs.sh <story file>" >&2; exit 2; }
cat .agents/refs/staging-rules.md
cat .agents/refs/japanese-web-novel-narration-guard.md
[ ! -f author-rules.md ] || { cat .agents/refs/author-override.md; cat author-rules.md; }
echo
sh .agents/refs/guard-scan/scripts/list.sh --narration "$1"
