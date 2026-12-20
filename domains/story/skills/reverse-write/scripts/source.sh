#!/bin/sh
# Usage: source.sh <rewrite directory | a file in it | the story it was made from>
# Checks that plot.md, .chapters.tsv and script/<n>.md for every chapter are there, then
# starts the first chapter through chapter.sh, or, when an earlier run left chapters,
# prints them as Exists lines with the step to ask what to do with them.
set -eu
[ $# -eq 1 ] || { echo "usage: source.sh <rewrite directory>" >&2; exit 2; }
. "$(dirname -- "$0")/../../../refs/local-path.sh"
. "$(dirname -- "$0")/../../../../../shared/refs/prompt.sh"
dir=$(local_path "$1")
[ -e "$dir" ] || { echo "source: no such file or directory: $dir" >&2; exit 1; }
[ -d "$dir" ] || dir=$(dirname -- "$dir")
dir=${dir%/}
case $(basename -- "$dir") in script|draft) [ ! -f "$dir/../plot.md" ] || dir=$(dirname -- "$dir") ;; esac
[ -f "$dir/.chapters.tsv" ] || [ ! -d "$dir/rewrite" ] || dir=$dir/rewrite
dir=${dir#./}
total=$(awk 'END { print NR }' "$dir/.chapters.tsv" 2>/dev/null) || total=0
lack=
[ "$total" -gt 0 ] || lack=" .chapters.tsv"
[ -s "$dir/plot.md" ] || lack="$lack plot.md"
taken=
n=0
while [ "$n" -lt "$total" ]; do
  n=$((n + 1))
  [ -s "$dir/script/$n.md" ] || lack="$lack script/$n.md"
  for f in "$dir/draft/$n.txt" "$dir/$n.txt"; do
    [ ! -e "$f" ] || taken="${taken}Exists: $f
"
  done
done
[ -z "$lack" ] || { echo "source: $dir lacks$lack; ask the user for the directory that holds them" >&2; exit 1; }
chapter=$(dirname -- "$0")/chapter.sh
if [ -n "$taken" ]; then
  printf '%s' "$taken"
  prompt exists chapter="$chapter" dir="$dir"
  exit 0
fi
exec sh "$chapter" "$dir"
