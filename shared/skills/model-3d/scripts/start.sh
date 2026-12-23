#!/bin/sh
# Usage: start.sh [name]
# Prints the model's reference files and its build script, then how to build it. Without a name it
# takes the only model with frames under models/, else lists them.
set -eu
[ $# -le 1 ] || { echo "usage: start.sh [name]" >&2; exit 2; }
. "$(dirname -- "$0")/../../../refs/prompt.sh"
. "$(dirname -- "$0")/blender.sh"
name=${1:-}
if [ -z "$name" ]; then
  names=$(for d in models/*/ref/frames; do [ ! -d "$d" ] || basename "${d%/ref/frames}"; done)
  [ -n "$names" ] || { echo "start.sh: no models/<name>/ref/frames here; tell the user the turntable video has to be made first, then stop" >&2; exit 1; }
  if [ "$(printf '%s\n' "$names" | wc -l)" -gt 1 ]; then
    printf '%s\n' "$names" | sed 's/^/model	/'
    prompt pick self="$(dirname -- "$0")"
    exit 0
  fi
  name=$names
fi
ref=models/$name/ref
[ -d "$ref/frames" ] || { echo "start.sh: no $ref/frames; tell the user the turntable video has to be made first, then stop" >&2; exit 1; }
blender=$(find_blender)
build=models/$name/build.py
printf 'blender\t%s\n' "$("$blender" --version | head -n 1)"
for v in front left back right top quarter bottom; do [ ! -f "$ref/$v.png" ] || printf 'view\t%s\n' "$ref/$v.png"; done
printf 'sheet\t%s\n' "$ref/sheet.png"
printf 'frames\t%s\n' "$ref/frames"
[ ! -f "$build" ] || printf 'existing\t%s\n' "$build"
prompt build self="$(dirname -- "$0")" name="$name" build="$build"
