#!/bin/sh
# Usage: split.sh <name> <view>=<number>[+<number>]...
# Cuts the numbered shapes out of models/<name>/ref/views.png into <view>.png for front, left, back,
# right, top, quarter or bottom, each centered in a frame of the video, the four sides at one height.
# Earlier views move to old/. Prints the paths, the views still missing and what the reader does next.
set -eu
[ $# -ge 2 ] || { echo "usage: split.sh <name> <view>=<number>[+<number>]..." >&2; exit 2; }
. "$(dirname -- "$0")/../../../refs/prompt.sh"
. "$(dirname -- "$0")/../../../refs/model/image.sh"
. "$(dirname -- "$0")/../../../refs/model/uv.sh"
. "$(dirname -- "$0")/stash.sh"
check_name "$1"
name=$1
shift
self=$(dirname -- "$0")
ref=models/$name/ref
[ -f "$ref/views.png" ] || { echo "split.sh: no $ref/views.png; run sheet.sh first" >&2; exit 1; }
need_uv
rm -rf "$ref/cut"
mkdir -p "$ref/cut"
trap 'rm -rf "$ref/cut"' EXIT
uv run --quiet --script "$self/split.py" cut "$ref/views.png" "$ref/cut" "$@"
# All of them, not only the ones cut, since the rest would be views of an earlier sheet.
for v in front left back right top quarter bottom; do stash "$ref" "$v"; done
for v in front left back right top quarter bottom; do
  [ -f "$ref/cut/$v.png" ] || continue
  mv "$ref/cut/$v.png" "$ref/$v.png"
  printf 'view\t%s\n' "$ref/$v.png"
done
for v in left back right top; do [ -f "$ref/$v.png" ] || printf 'missing\t%s\n' "$v"; done
prompt views self="$self" name="$name" ref="$ref"
