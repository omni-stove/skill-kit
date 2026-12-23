#!/bin/sh
# Usage: render.sh <name>
# Runs models/<name>/build.py in Blender in the background and writes beside it <name>.blend,
# <name>.glb, <name>.fbx, compare/{0,30,60}.png, each with four reference frames 90 degrees apart
# above the model rendered from the same angles, and compare/outline.png, the outlines of the
# model and of each view laid over each other. Prints the model's size and counts, how far its
# outline is from each view's, the comparisons, and what the reader does next.
set -eu
[ $# -eq 1 ] || { echo "usage: render.sh <name>" >&2; exit 2; }
. "$(dirname -- "$0")/../../../refs/prompt.sh"
. "$(dirname -- "$0")/blender.sh"
name=$1 dir=models/$1
[ -f "$dir/build.py" ] || { echo "render.sh: no $dir/build.py; write it first" >&2; exit 1; }
[ -d "$dir/ref/frames" ] || { echo "render.sh: no $dir/ref/frames; make the turntable video first" >&2; exit 1; }
blender=$(find_blender)
log=$(mktemp)
trap 'rm -f "$log"' EXIT
"$blender" --background --factory-startup --python-exit-code 1 --python "$(dirname -- "$0")/render.py" -- "$dir" "$name" > "$log" 2>&1 ||
  { echo "render.sh: Blender failed; fix $dir/build.py and run this again" >&2; tail -n 30 "$log" >&2; exit 1; }
sed -n 's/^@//p' "$log"
if [ -f .agents/refs/engine.sh ]; then
  . .agents/refs/engine.sh
  prompt compare self="$(dirname -- "$0")" name="$name" dir="$dir"
  prompt engine engine="$(engine_name)" to="$(source_root)/Models/$name" dir="$dir" name="$name"
else
  prompt compare self="$(dirname -- "$0")" name="$name" dir="$dir"
fi
