#!/bin/sh
# Usage: finish.sh <plot file>
# Removes the record of the story so far and prints the hand-off that asks the author
# what is wrong in the draft.
set -eu
[ $# -eq 1 ] || { echo "usage: finish.sh <plot file>" >&2; exit 2; }
. "$(dirname -- "$0")/../../../refs/local-path.sh"
. "$(dirname -- "$0")/../../../../../shared/refs/prompt.sh"
. "$(dirname -- "$0")/paths.sh"
f=$(local_path "$1")
out=$(draft_out "$f")
events=$(draft_events "$f")
[ -f "$out" ] || { echo "draft: no such file: $out; run neon.sh first" >&2; exit 1; }
rm -f "$events"
prompt hand-off out="$out"
