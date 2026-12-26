#!/bin/sh
# Usage: scan.sh <story file>
# Fixes the story file in place through author-format.sh at the repo root when it
# exists, then prints the checks to run on the file and, grouped by check as
# <line number>:<line>, the lines that call for one, with those author-format.sh prints
# and, when author-rules.md exists at the repo root, those endings.sh prints.
set -eu
[ $# -eq 1 ] || { echo "usage: scan.sh <story file>" >&2; exit 2; }
. "$(dirname -- "$0")/../../local-path.sh"
. "$(dirname -- "$0")/../../../../../shared/refs/prompt.sh"
f=$(local_path "$1")
[ -f "$f" ] || { echo "scan: no such file: $f" >&2; exit 1; }
fmt=
[ ! -f author-format.sh ] || fmt=$(sh author-format.sh "$f")

prompt checks
sh "$(dirname -- "$0")/list.sh" "$f"
# The guards leave how endings vary to the author's rules, so nothing judges these without them.
[ ! -f author-rules.md ] || sh "$(dirname -- "$0")/endings.sh" "$f"
[ -z "$fmt" ] || printf '%s\n' "$fmt"
