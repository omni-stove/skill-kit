#!/bin/sh
# Usage: neon.sh [--new] <plot file>
# Sends the plot to the Gemini model named by DRAFT_GEMINI_MODEL (default gemini-4-neon;
# GEMINI_API_KEY, thinking high) through the Interactions API with no writing rules, and
# appends the reply to the draft. --new starts the draft afresh; without it the request
# carries the record of the story so far, which must be saved. Then prints the lines the
# reply took and the step to record the story so far.
set -eu
new=
if [ "${1:-}" = --new ]; then new=1; shift; fi
[ $# -eq 1 ] || { echo "usage: neon.sh [--new] <plot file>" >&2; exit 2; }
. "$(dirname -- "$0")/../../../refs/local-path.sh"
. "$(dirname -- "$0")/../../../../../shared/refs/prompt.sh"
. "$(dirname -- "$0")/paths.sh"
f=$(local_path "$1")
[ -f "$f" ] || { echo "draft: no such file: $f" >&2; exit 1; }
[ -n "${GEMINI_API_KEY:-}" ] || { echo "draft: GEMINI_API_KEY is not set; ask the user to export it and run this again" >&2; exit 1; }
model=${DRAFT_GEMINI_MODEL:-gemini-4-neon}
out=$(draft_out "$f")
events=$(draft_events "$f")
if [ -n "$new" ]; then
  in=$(prompt request-new plot="$(cat "$f")")
else
  [ -s "$events" ] || { echo "draft: $events is missing or empty; save the story so far there and run this again" >&2; exit 1; }
  in=$(prompt request-next plot="$(cat "$f")" events="$(cat "$events")")
fi
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
printf '%s' "$in" > "$tmp"
# Through a file, not --arg: a long plot would pass the exec argument limit.
res=$(jq -n --arg model "$model" --rawfile in "$tmp" \
  '{model: $model, input: $in, generation_config: {thinking_level: "high"}}' |
  curl -sS --max-time 590 \
  -H "x-goog-api-key: $GEMINI_API_KEY" -H 'Content-Type: application/json' \
  -X POST --data-binary @- \
  https://generativelanguage.googleapis.com/v1beta/interactions 2>&1) || { echo "draft: $model failed: $res" >&2; exit 1; }
# The status is not checked: a reply cut at the output limit is still a part of the draft.
text=$(printf '%s' "$res" | jq -r '[.steps[]? | select(.type == "model_output") | .content[]? | select(.type == "text") | .text] | join("")' 2>/dev/null) || text=
[ -n "$text" ] || { echo "draft: $model returned no text: $res" >&2; exit 1; }
mkdir -p "$(dirname -- "$out")"
if [ -n "$new" ]; then
  rm -f "$events"
  : > "$out"
fi
from=$(( $(wc -l < "$out") + 1 ))
printf '%s\n' "$text" >> "$out"
to=$(wc -l < "$out" | tr -d ' ')
prompt next from="$from" to="$to" out="$out" events="$events" file="$f" \
  neon="$(dirname -- "$0")/neon.sh" finish="$(dirname -- "$0")/finish.sh"
