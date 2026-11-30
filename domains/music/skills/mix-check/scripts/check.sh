#!/usr/bin/env bash
# Measure an exported mix against reference tracks: loudness, band balance, low-end mono,
# stereo phase, kick-bass overlap and export accidents.
# usage: check.sh <mix> [--ref <file>]... [--kick <file> --bass <file>]
#   <mix>           the exported mix (wav, aiff, flac, mp3 or m4a)
#   --ref <file>    a reference track; repeatable
#   --kick, --bass  the kick and bass stems, both or neither
# Prints one tab-separated section per check, then what to report.
set -euo pipefail
. "$(dirname -- "$0")/../../../../../shared/refs/prompt.sh"

[ "$#" -ge 1 ] || { echo "usage: check.sh <mix> [--ref <file>]... [--kick <file> --bass <file>]" >&2; exit 2; }
if ! grep -qE '^"?uv"? *=' mise.toml 2>/dev/null || ! command -v uv >/dev/null; then
  echo "check.sh: uv is not listed under [tools] in mise.toml — add uv = \"<major of \`mise latest uv\`>\" there, run \`mise install\`, then run this again" >&2
  exit 1
fi

uv run --quiet --script "$(dirname -- "$0")/analyze.py" "$@"
prompt report
