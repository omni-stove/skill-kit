#!/bin/sh
# Usage: sheet.sh <name> <tall|wide> <quarter|bottom> [image]   (the prompt on stdin)
# Generates one sheet of six views, from the image when given, into models/<name>/ref/views.png:
# front, left, back, right, top, and a front quarter or the bottom. An earlier sheet moves to old/.
# Numbers the shapes it finds on the sheet in numbered.png, and prints both paths, the shapes'
# boxes and what the reader does next.
set -eu
[ $# -eq 3 ] || [ $# -eq 4 ] || { echo "usage: sheet.sh <name> <tall|wide> <quarter|bottom> [image]   (the prompt on stdin)" >&2; exit 2; }
. "$(dirname -- "$0")/../../../refs/prompt.sh"
. "$(dirname -- "$0")/../../../refs/model/image.sh"
. "$(dirname -- "$0")/../../../refs/model/uv.sh"
. "$(dirname -- "$0")/stash.sh"
check_name "$1"
name=$1 shape=$2 last=$3
# Three by two frames of the 720p video, so that a view keeps its detail once cut out.
case $shape in
  tall) size=2160x2560 ;;
  wide) size=3840x1440 ;;
  *) echo "sheet.sh: the shape must be tall or wide, not $shape" >&2; exit 2 ;;
esac
case $last in
  quarter) sixth="from the front and its own left at once, an eighth of a turn round and slightly above" ;;
  bottom) sixth="from straight below, its front pointing to the top edge of the picture" ;;
  *) echo "sheet.sh: the sixth view must be quarter or bottom, not $last" >&2; exit 2 ;;
esac
shift 3
[ $# -eq 0 ] || [ -f "$1" ] || { echo "sheet.sh: no such image: $1" >&2; exit 1; }
need_uv
self=$(dirname -- "$0")
ref=models/$name/ref
subject=$(cat)
prompt sheet subject="$subject" sixth="$sixth" | image "$size" "$ref/new.png" "$@"
stash "$ref" views
mv "$ref/new.png" "$ref/views.png"
printf 'sheet\t%s\n' "$ref/views.png"
uv run --quiet --script "$self/split.py" find "$ref/views.png" "$ref/numbered.png"
printf 'numbered\t%s\n' "$ref/numbered.png"
prompt numbered self="$self" name="$name" shape="$shape" last="$last"
