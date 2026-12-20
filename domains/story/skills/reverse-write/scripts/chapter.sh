#!/bin/sh
# Usage: chapter.sh <rewrite directory>
# Sends the plot and the chapters so far to the Gemini model named by DRAFT_GEMINI_MODEL
# (default gemini-4-neon) to write the first chapter that has neither draft/<n>.txt nor
# <n>.txt, at the length of the original chapter when its story file is still there, and
# saves it as draft/<n>.txt. Prints the step to run this again while chapters are left to
# draft; then <draft>, <script file> and <output file>, tab-separated, for each chapter
# without <n>.txt, the step that revises them, and the hand-off.
set -eu
[ $# -eq 1 ] || { echo "usage: chapter.sh <rewrite directory>" >&2; exit 2; }
. "$(dirname -- "$0")/../../../refs/gemini.sh"
. "$(dirname -- "$0")/../../../refs/text-length.sh"
. "$(dirname -- "$0")/../../../../../shared/refs/prompt.sh"
dir=$1
tsv=$dir/.chapters.tsv
[ -s "$tsv" ] || { echo "chapter: $tsv is missing or empty; ask the user for the directory that holds it" >&2; exit 1; }
tab=$(printf '\t')
req=$(mktemp)
so_far=$(mktemp)
trap 'rm -f "$req" "$so_far"' EXIT

wrote=
more=
left=
n=0
while IFS=$tab read -r f from to title || [ -n "$f" ]; do
  n=$((n + 1))
  draft=$dir/draft/$n.txt
  out=$dir/$n.txt
  if [ ! -s "$out" ] && [ ! -s "$draft" ]; then
    if [ -n "$wrote" ]; then more=1; break; fi
    {
      prompt request n="$n" title="$title"
      [ ! -f "$f" ] || prompt length length="$(sed -n "${from},${to}p" "$f" | text_length)"
      printf '\n# Plot\n\n'
      cat "$dir/plot.md"
      [ ! -s "$so_far" ] || { printf '\n# The story so far\n\n'; cat "$so_far"; }
    } > "$req"
    model=${DRAFT_GEMINI_MODEL:-gemini-4-neon}
    res=$(gemini reverse-write "$model" "$req" < /dev/null) || exit 1
    # A reply cut at the output limit would pass for a whole chapter in every later run.
    [ "$(printf '%s' "$res" | jq -r '.status // empty' 2>/dev/null)" = completed ] || { echo "reverse-write: $model did not complete chapter $n; run this again: $res" >&2; exit 1; }
    text=$(gemini_text "$res")
    [ -n "$text" ] || { echo "reverse-write: $model returned no text; run this again: $res" >&2; exit 1; }
    mkdir -p "$dir/draft"
    printf '%s\n' "$text" > "$draft"
    wrote=1
  fi
  if [ -s "$out" ]; then
    cat "$out"
  else
    cat "$draft"
    left="$left$draft$tab$dir/script/$n.md$tab$out
"
  fi >> "$so_far"
  echo >> "$so_far"
done < "$tsv"

if [ -n "$more" ]; then
  prompt again chapter="$0" dir="$dir"
  exit 0
fi
if [ -n "$left" ]; then
  printf '%s' "$left"
  prompt revise plot="$dir/plot.md" check="$(dirname -- "$0")/check.sh"
fi
prompt hand-off dir="$dir" last="$n"
