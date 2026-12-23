#!/bin/sh
# Usage: check.sh
# Prints a "missing" line for each of OPENAI_API_KEY, FAL_KEY and ffmpeg that is not there, then
# what to do about them; nothing when all are there.
set -eu
. "$(dirname -- "$0")/../../../refs/prompt.sh"
missing=
[ -n "${OPENAI_API_KEY:-}" ] || missing="$missing OPENAI_API_KEY"
[ -n "${FAL_KEY:-}" ] || missing="$missing FAL_KEY"
command -v ffmpeg >/dev/null || missing="$missing ffmpeg"
[ -n "$missing" ] || exit 0
echo
for m in $missing; do printf 'missing\t%s\n' "$m"; done
prompt missing
