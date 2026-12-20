#!/bin/sh
# Usage: refs.sh [<story file>]
# Prints the rules to check by, author-rules.md (when it exists), then, given a story
# file, its lines the narration guard calls to judge.
set -eu
cat .agents/refs/staging-rules.md
cat .agents/refs/japanese-web-novel-narration-guard.md
[ ! -f author-rules.md ] || { cat .agents/refs/author-override.md; cat author-rules.md; }
[ $# -eq 0 ] || { echo; sh .agents/refs/guard-scan/scripts/list.sh --narration "$1"; }
