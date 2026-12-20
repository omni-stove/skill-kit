#!/bin/sh
# Usage: chapters.sh <output directory>
# Reads the chapter list, <output directory>/.chapters.tsv: <story file>, <first line>,
# <last line> and <title> per chapter, tab-separated. Fails when the chapters of a story
# file do not cover its lines in order. Prints <story file>, <first line>, <last line>,
# <title> and <script file> for each chapter whose script file is not there yet, the script
# file being script/<chapter number>.md, then the step that writes them.
set -eu
[ $# -eq 1 ] || { echo "usage: chapters.sh <output directory>" >&2; exit 2; }
. "$(dirname -- "$0")/../../../../../shared/refs/prompt.sh"
out=$1
tsv=$out/.chapters.tsv
fail() { echo "chapters: $1; correct $tsv and run this again" >&2; exit 1; }
[ -s "$tsv" ] || fail "$tsv is missing or empty"
tab=$(printf '\t')
file=
end=0
total=0
n=0
left=
while IFS=$tab read -r f from to title || [ -n "$f" ]; do
  n=$((n + 1))
  case $from$to in ''|*[!0-9]*) fail "line $n does not give a first and a last line number" ;; esac
  if [ "$f" != "$file" ]; then
    [ "$end" -eq "$total" ] || fail "lines $((end + 1))-$total of $file are in no chapter"
    [ -f "$f" ] || fail "line $n names no story file: $f"
    file=$f
    end=0
    total=$(awk 'END { print NR }' "$f")
  fi
  [ "$from" -eq $((end + 1)) ] && [ "$to" -ge "$from" ] && [ "$to" -le "$total" ] ||
    fail "line $n gives $from-$to where $f goes on from $((end + 1)) to $total at most"
  end=$to
  [ -e "$out/script/$n.md" ] || left="$left$f$tab$from$tab$to$tab$title$tab$out/script/$n.md
"
done < "$tsv"
[ "$end" -eq "$total" ] || fail "lines $((end + 1))-$total of $file are in no chapter"
if [ -n "$left" ]; then
  printf '%s' "$left"
  prompt script check="$(dirname -- "$0")/check.sh"
fi
prompt reply out="$out"
