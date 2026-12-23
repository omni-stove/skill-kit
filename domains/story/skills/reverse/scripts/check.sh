#!/bin/sh
# Usage: check.sh <script file> <story file> <first line> <last line>
# Puts the instruction to revise the story by it at the top of the script file, once, then
# prints, as <line number>:<quote>, each 「」 quote in those lines of the story file that the
# script file does not hold word for word as many times, then the step to add them; prints
# nothing when none is missing.
set -eu
[ $# -eq 4 ] || { echo "usage: check.sh <script file> <story file> <first line> <last line>" >&2; exit 2; }
. "$(dirname -- "$0")/../../../refs/local-path.sh"
. "$(dirname -- "$0")/../../../refs/quotes.sh"
. "$(dirname -- "$0")/../../../../../shared/refs/prompt.sh"
script=$(local_path "$1")
f=$(local_path "$2")
[ -f "$f" ] || { echo "check: no such file: $f" >&2; exit 1; }
[ -s "$script" ] || { echo "check: $script is missing or empty; write the script there and run this again" >&2; exit 1; }

header=$(prompt header)
if [ "$(head -n 1 "$script")" != "$header" ]; then
  body=$(cat "$script")
  printf '%s\n\n%s\n' "$header" "$body" > "$script"
fi

found=$(lacking_quotes "$script" "$f" "$3" "$4")
[ -n "$found" ] || exit 0
printf '%s\n' "$found"
prompt missing script="$script" again="$0 \"$script\" \"$f\" $3 $4"
