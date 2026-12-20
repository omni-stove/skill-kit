#!/bin/sh
# Usage: story.sh <story file | directory>
# Prints each story file with its line count, tab-separated — a directory's .txt files in
# natural order, synopsis and dotfiles excluded — the files of an earlier run as Exists
# lines, and the step that writes the plot and the chapter list, which leads to chapters.sh.
# The output directory, created here, is rewrite/ beside the story files.
set -eu
[ $# -eq 1 ] || { echo "usage: story.sh <story file | directory>" >&2; exit 2; }
. "$(dirname -- "$0")/../../../refs/local-path.sh"
. "$(dirname -- "$0")/../../../../../shared/refs/prompt.sh"
here=$(dirname -- "$0")
src=$(local_path "$1")
if [ -d "$src" ]; then
  dir=${src%/}
  list=$(find "$dir" -maxdepth 1 -type f -name '*.txt' ! -name 'synopsis*' ! -name '.*' | sort -V)
  [ -n "$list" ] || { echo "story: no .txt story file in $src; give the directory that holds them" >&2; exit 1; }
elif [ -f "$src" ]; then
  dir=$(dirname -- "$src")
  list=$src
else echo "story: no such file or directory: $src" >&2; exit 1; fi
out=$dir/rewrite
out=${out#./}
mkdir -p "$out/script"

printf '%s\n' "$list" | while IFS= read -r f; do
  printf '%s\t%s\n' "$f" "$(awk 'END { print NR }' "$f")"
done
taken=$(for f in "$out/plot.md" "$out/script"/*.md; do
  [ ! -e "$f" ] || printf 'Exists: %s\n' "$f"
done)
if [ -n "$taken" ]; then
  printf '%s\n' "$taken"
  if [ -f "$out/plot.md" ] && [ -s "$out/.chapters.tsv" ]; then
    prompt resume chapters="$here/chapters.sh" out="$out"
  else
    prompt overwrite
  fi
fi

# Bytes under LC_ALL=C, so any locale gives the same count; kana tells Japanese from English.
all=$(printf '%s\n' "$list" | while IFS= read -r f; do cat "$f"; echo; done)
if printf '%s' "$all" | LC_ALL=C grep "$(printf '\343\201')" >/dev/null; then
  length=$(printf '%s' "$all" | LC_ALL=C sed 's/　//g' | LC_ALL=C tr -d ' \t\r\n' | LC_ALL=C tr -d '\200-\277' | wc -c | tr -d ' ')字
else
  length="$(printf '%s' "$all" | LC_ALL=C wc -w | tr -d ' ') words"
fi
prompt plot out="$out" length="$length" chapters="$here/chapters.sh" \
  skeleton="$here/../../../refs/plot-skeleton.sh"
cat "$here/../../../refs/plot-format.txt"
echo ---
