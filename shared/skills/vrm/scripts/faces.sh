#!/bin/sh
# Usage: faces.sh <name> [<expression> [correction]]
# Generates the character's face from the front view into models/<name>/ref/faces/<expression>.png:
# neutral first, then happy, angry, sad, relaxed and surprised from it, or the one named alone; the
# correction is added to its prompt. A face it replaces moves to faces/old/. Prints the paths and
# what the reader does next.
set -eu
[ $# -ge 1 ] && [ $# -le 3 ] || { echo "usage: faces.sh <name> [<expression> [correction]]" >&2; exit 2; }
. "$(dirname -- "$0")/../../../refs/prompt.sh"
. "$(dirname -- "$0")/../../../refs/model/image.sh"
check_name "$1"
name=$1 list=${2:-neutral happy angry sad relaxed surprised} note=${3:-}
[ $# -lt 2 ] || check_name "$2"
ref=models/$name/ref
faces=$ref/faces
[ -f "$ref/front.png" ] || { echo "faces.sh: no $ref/front.png; tell the user the character's views have to be made first, then stop" >&2; exit 1; }
[ $# -eq 1 ] || [ "$2" = neutral ] || [ -f "$faces/neutral.png" ] || { echo "faces.sh: no $faces/neutral.png; run faces.sh $name first" >&2; exit 1; }
for e in $list; do
  if [ "$e" = neutral ]; then
    prompt neutral note="$note" | image 1024x1024 "$faces/new.png" "$ref/front.png"
  else
    prompt expression expression="$e" note="$note" | image 1024x1024 "$faces/new.png" "$faces/neutral.png"
  fi
  if [ -f "$faces/$e.png" ]; then
    mkdir -p "$faces/old"
    n=1
    while [ -e "$faces/old/$e-$n.png" ]; do n=$((n + 1)); done
    mv "$faces/$e.png" "$faces/old/$e-$n.png"
  fi
  mv "$faces/new.png" "$faces/$e.png"
  printf 'face\t%s\n' "$faces/$e.png"
done
prompt faces-made self="$(dirname -- "$0")" name="$name"
