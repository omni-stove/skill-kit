#!/bin/sh
# Usage: view.sh <name> <front|left|back|right|top|quarter|bottom> [correction]
# Generates one view again from the others into models/<name>/ref/<view>.png, the correction added
# to its prompt. The view it replaces moves to old/. Prints the path and what the reader does next.
set -eu
[ $# -eq 2 ] || [ $# -eq 3 ] || { echo "usage: view.sh <name> <front|left|back|right|top|quarter|bottom> [correction]" >&2; exit 2; }
. "$(dirname -- "$0")/../../../refs/prompt.sh"
. "$(dirname -- "$0")/../../../refs/model/image.sh"
. "$(dirname -- "$0")/stash.sh"
check_name "$1"
name=$1 v=$2 note=${3:-}
ref=models/$name/ref
[ -f "$ref/front.png" ] || { echo "view.sh: no $ref/front.png; run sheet.sh and split.sh first" >&2; exit 1; }
# The edge the front points to, since image models confuse the subject's left with the picture's.
case $v in
  front) view="straight from the front, as in the first picture" ;;
  left) view="exactly from its own left side, a quarter turn from the front, so that its front points to the left edge of the picture" ;;
  right) view="exactly from its own right side, a quarter turn from the front, so that its front points to the right edge of the picture" ;;
  back) view="exactly from behind, a half turn from the front, so that its front is hidden and what is on the left of the front view is on the right" ;;
  top) view="from straight above, so that its front points to the bottom edge of the picture and only its upper side shows" ;;
  quarter) view="from the front and its own left at once, an eighth of a turn round and slightly above" ;;
  bottom) view="from straight below, so that its front points to the top edge of the picture and only its underside shows" ;;
  *) echo "view.sh: no such view: $v" >&2; exit 2 ;;
esac
# PNG keeps its width and height in bytes 16-23, big-endian.
size=$(od -An -tu1 -j16 -N8 "$ref/front.png" | awk 'NF {w = $3 * 256 + $4; h = $7 * 256 + $8; print w "x" h}')
set -- "$ref/front.png"
for other in left back right top quarter bottom; do
  [ "$other" = "$v" ] || [ ! -f "$ref/$other.png" ] || set -- "$@" "$ref/$other.png"
done
prompt view view="$view" note="$note" | image "$size" "$ref/new.png" "$@"
stash "$ref" "$v"
mv "$ref/new.png" "$ref/$v.png"
printf 'view\t%s\n' "$ref/$v.png"
prompt views self="$(dirname -- "$0")" name="$name" ref="$ref"
