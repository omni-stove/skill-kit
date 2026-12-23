#!/bin/sh
# Usage: render.sh <name>
# Runs models/<name>/avatar.py on the base and writes beside it <name>.vrm (VRM 1.0), <name>.blend
# and, in compare/, the views and frames beside the avatar, its outline over the views', its faces
# beside the reference faces, and it in four poses. Prints its size and counts, how far its outline
# is from each view's, the comparisons, and what the reader does next.
set -eu
[ $# -eq 1 ] || { echo "usage: render.sh <name>" >&2; exit 2; }
. "$(dirname -- "$0")/../../../refs/prompt.sh"
self=$(dirname -- "$0")
name=$1 dir=models/$1
for f in base.vrm avatar.py ref/front.png; do
  [ -f "$dir/$f" ] || { echo "render.sh: no $dir/$f; run start.sh $name and follow it" >&2; exit 1; }
done
log=$(mktemp)
trap 'rm -f "$log"' EXIT
uv run --quiet --script "$self/render.py" "$dir" "$name" > "$log" 2>&1 ||
  { echo "render.sh: the build failed; fix $dir/avatar.py and run this again" >&2; tail -n 30 "$log" >&2; exit 1; }
sed -n 's/^@//p' "$log"
prompt compare self="$self" name="$name" dir="$dir"
[ -f .agents/refs/engine.sh ] || exit 0
. .agents/refs/engine.sh
case $(engine_name | tr '[:upper:]' '[:lower:]') in
  *unity*) importer="UniVRM (https://github.com/vrm-c/UniVRM)" ;;
  *godot*) importer="godot-vrm (https://github.com/V-Sekai/godot-vrm)" ;;
  *unreal*) importer="VRM4U (https://github.com/ruyo/VRM4U)" ;;
  *) importer="a VRM 1.0 importer" ;;
esac
prompt engine engine="$(engine_name)" to="$(source_root)/Models/$name" dir="$dir" name="$name" importer="$importer"
