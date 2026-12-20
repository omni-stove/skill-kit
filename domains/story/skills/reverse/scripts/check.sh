#!/bin/sh
# Usage: check.sh <script file> <story file> <first line> <last line>
# Puts the instruction to revise the story by it at the top of the script file, once, then
# prints, as <line number>:<quote>, each 「」 quote in those lines of the story file that the
# script file does not hold word for word as many times, then the step to add them; prints
# nothing when none is missing.
set -eu
[ $# -eq 4 ] || { echo "usage: check.sh <script file> <story file> <first line> <last line>" >&2; exit 2; }
. "$(dirname -- "$0")/../../../refs/local-path.sh"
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

# A quote left open at the end of a line counts as one up to there, so a line of dialogue
# that runs over several lines is still checked.
quotes() {
  LC_ALL=C awk -v o='「' -v c='」' -v from="$2" -v to="$3" 'NR >= from && (!to || NR <= to) {
    sub(/\r$/, "")
    while (i = index($0, o)) {
      $0 = substr($0, i)
      e = index($0, c)
      q = e ? substr($0, 1, e + length(c) - 1) : $0
      print NR "\t" q
      $0 = substr($0, length(q) + 1)
    }
  }' "$1"
}
found=$({ quotes "$script" 1 0 | sed 's/^/s	/'; quotes "$f" "$3" "$4" | sed 's/^/f	/'; } |
  LC_ALL=C awk -F '\t' '
    { q = $0; sub(/^[sf]\t[0-9]+\t/, "", q) }
    $1 == "s" { have[q]++; next }
    have[q]-- <= 0 { print $2 ":" q }')
[ -n "$found" ] || exit 0
printf '%s\n' "$found"
prompt missing script="$script" again="$0 \"$script\" \"$f\" $3 $4"
