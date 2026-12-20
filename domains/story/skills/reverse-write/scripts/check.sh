#!/bin/sh
# Usage: check.sh <chapter file> <script file>
# Prints, as <line number of the script file>:<quote>, each spoken line of the script that
# the chapter does not hold word for word as many times, then the step to add them; prints
# nothing when none is missing.
set -eu
[ $# -eq 2 ] || { echo "usage: check.sh <chapter file> <script file>" >&2; exit 2; }
. "$(dirname -- "$0")/../../../refs/local-path.sh"
. "$(dirname -- "$0")/../../../refs/quotes.sh"
. "$(dirname -- "$0")/../../../../../shared/refs/prompt.sh"
out=$(local_path "$1")
script=$(local_path "$2")
[ -s "$out" ] || { echo "check: $out is missing or empty; save the chapter there and run this again" >&2; exit 1; }
[ -f "$script" ] || { echo "check: no such file: $script" >&2; exit 1; }
# Emptied, not deleted, so that the line numbers stay those of the script file.
found=$(LC_ALL=C sed -E 's/^[[:space:]]*([-*][[:space:]]+)?(\[|\(|#|>|（|［).*//' "$script" |
  lacking_quotes "$out" - 1 0)
[ -n "$found" ] || exit 0
printf '%s\n' "$found"
prompt missing out="$out" script="$script" again="$0 \"$out\" \"$script\""
