#!/bin/sh
# Usage: gemini.sh <plot file> <output file>
# Sends the plot file's text, with prompts/system.txt as the system instruction, to the
# Gemini model named by WRITE_GEMINI_MODEL (default gemini-4-neon; GEMINI_API_KEY,
# thinking high), writes the reply to the output file, then prints what check.sh gives for it.
# When the model fails, leaves the output file as it was.
set -eu
[ $# -eq 2 ] || { echo "usage: gemini.sh <plot file> <output file>" >&2; exit 2; }
. "$(dirname -- "$0")/../../../refs/local-path.sh"
. "$(dirname -- "$0")/../../../refs/gemini.sh"
. "$(dirname -- "$0")/../../../../../shared/refs/prompt.sh"
f=$(local_path "$1")
out=$(local_path "$2")
[ -f "$f" ] || { echo "write: no such file: $f" >&2; exit 1; }
model=${WRITE_GEMINI_MODEL:-gemini-4-neon}
fail() {
  echo "write: tell the user, and only if they want it written without Gemini run: env -u GEMINI_API_KEY $(dirname -- "$0")/source.sh \"$f\"" >&2
  exit 1
}
res=$(gemini write "$model" "$f" "$(dirname -- "$0")/../prompts/system.txt") || fail
[ "$(printf '%s' "$res" | jq -r '.status // empty' 2>/dev/null)" = completed ] || { echo "write: $model failed: $res" >&2; fail; }
text=$(gemini_text "$res")
[ -n "$text" ] || { echo "write: $model returned no text: $res" >&2; fail; }
printf '%s\n' "$text" > "$out"
prompt wrote model="$model" out="$out" src="$f"
exec sh "$(dirname -- "$0")/check.sh" "$f" "$out"
