#!/bin/sh
# Usage: source.sh <plot file>
# Starts the draft through neon.sh --new, or, when the draft already exists, prints the
# step to ask before overwriting it.
set -eu
[ $# -eq 1 ] || { echo "usage: source.sh <plot file>" >&2; exit 2; }
. "$(dirname -- "$0")/../../../refs/local-path.sh"
. "$(dirname -- "$0")/../../../../../shared/refs/prompt.sh"
. "$(dirname -- "$0")/paths.sh"
f=$(local_path "$1")
[ -f "$f" ] || { echo "draft: no such file: $f" >&2; exit 1; }
out=$(draft_out "$f")
neon=$(dirname -- "$0")/neon.sh
if [ -f "$out" ]; then
  prompt exists out="$out" neon="$neon" file="$f"
  exit 0
fi
exec sh "$neon" --new "$f"
