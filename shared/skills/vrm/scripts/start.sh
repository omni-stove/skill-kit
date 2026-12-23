#!/bin/sh
# Usage: start.sh <name> [female|male|<file.vrm>]
# Puts the avatar's base at models/<name>/base.vrm: VRoid's CC0 female or male sample, downloaded
# once into ~/.cache/skill-kit, or the given file. Prints the views, the base and the scripts, then
# the next step; without a base it prints how to pick one.
set -eu
[ $# -eq 1 ] || [ $# -eq 2 ] || { echo "usage: start.sh <name> [female|male|<file.vrm>]" >&2; exit 2; }
. "$(dirname -- "$0")/../../../refs/prompt.sh"
. "$(dirname -- "$0")/../../../refs/model/image.sh"
. "$(dirname -- "$0")/../../../refs/model/uv.sh"
check_name "$1"
self=$(dirname -- "$0")
name=$1 base=${2:-} dir=models/$1
for v in front left back right; do
  [ -f "$dir/ref/$v.png" ] || { echo "start.sh: no $dir/ref/$v.png; tell the user the character's views have to be made first, then stop" >&2; exit 1; }
done
need_uv
if [ -z "$base" ] && [ ! -f "$dir/base.vrm" ]; then
  printf 'view\t%s\n' "$dir/ref/front.png"
  prompt pick self="$self" name="$name"
  exit 0
fi
case $base in
  '') ;;
  female | male)
    # Pinned to a commit and checked, since the samples are read by a file parser unseen.
    from=https://raw.githubusercontent.com/madjin/vrm-samples/e16eb187100149a315ad92c3c9968f1d5baa6c7d/vroid/beta
    case $base in
      female) file=HairSample_Female.vrm sum=adfd242317aaabc773f31f7fff7b013979fbb5baa47e97427a78913d9cb4e979 ;;
      male) file=HairSample_Male.vrm sum=7aeca142dabbc26ba0f5b9c998c8f3cb6df341287d67788427ac837223785a3f ;;
    esac
    cache=${XDG_CACHE_HOME:-$HOME/.cache}/skill-kit
    if [ ! -f "$cache/$file" ]; then
      mkdir -p "$cache"
      curl -sSfL --max-time 300 -o "$cache/$file.part" "$from/$file" || { echo "start.sh: downloading $file failed; run this again" >&2; exit 1; }
      [ "$(shasum -a 256 "$cache/$file.part" | cut -d ' ' -f 1)" = "$sum" ] || { rm "$cache/$file.part"; echo "start.sh: $file is not the file expected; tell the user, then stop" >&2; exit 1; }
      mv "$cache/$file.part" "$cache/$file"
    fi
    cp "$cache/$file" "$dir/base.vrm" ;;
  *)
    [ -f "$base" ] || { echo "start.sh: no such file: $base" >&2; exit 1; }
    cp "$base" "$dir/base.vrm" ;;
esac
for v in front left back right top quarter bottom; do [ ! -f "$dir/ref/$v.png" ] || printf 'view\t%s\n' "$dir/ref/$v.png"; done
[ ! -d "$dir/ref/faces" ] || printf 'faces\t%s\n' "$dir/ref/faces"
[ ! -f "$dir/avatar.py" ] || printf 'existing\t%s\n' "$dir/avatar.py"
printf 'base\t%s\n' "$dir/base.vrm"
uv run --quiet --script "$self/inspect_base.py" "$dir/base.vrm"
if [ -d "$dir/ref/faces" ]; then prompt build self="$self" name="$name" dir="$dir"; else prompt faces self="$self" name="$name"; fi
