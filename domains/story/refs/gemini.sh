#!/bin/sh
# Sourced by the scripts that have a Gemini model write:
#   . "$(dirname -- "$0")/../../../refs/gemini.sh"
#   gemini <name> <model> <request file> [<system instruction file>]
#                         prints the API's reply as JSON; fails with a message led by
#                         <name> (GEMINI_API_KEY, thinking high)
#   gemini_text <reply>   prints the text in that reply
gemini() {
  [ -n "${GEMINI_API_KEY:-}" ] || { echo "$1: GEMINI_API_KEY is not set; ask the user to export it and run this again" >&2; return 1; }
  # Through a file, not --arg: a long request would pass the exec argument limit.
  _res=$(jq -n --arg model "$2" --rawfile in "$3" --rawfile sys "${4:-/dev/null}" \
    '{model: $model, input: $in, generation_config: {thinking_level: "high"}}
      + if $sys == "" then {} else {system_instruction: $sys} end' |
    curl -sS --max-time 590 \
    -H "x-goog-api-key: $GEMINI_API_KEY" -H 'Content-Type: application/json' \
    -X POST --data-binary @- \
    https://generativelanguage.googleapis.com/v1beta/interactions 2>&1) || { echo "$1: $2 failed: $_res" >&2; return 1; }
  printf '%s\n' "$_res"
}
gemini_text() {
  printf '%s' "$1" | jq -r '[.steps[]? | select(.type == "model_output") | .content[]? | select(.type == "text") | .text] | join("")' 2>/dev/null || :
}
