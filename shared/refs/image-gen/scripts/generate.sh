#!/bin/sh
# Usage: generate.sh <aspect ratio> <output .png>   (the prompt on stdin)
# Sends the prompt to Gemini when GEMINI_API_KEY is set, else to OpenAI when OPENAI_API_KEY is;
# IMAGE_PROVIDER=gemini|openai picks one when both are. The model is IMAGE_GEMINI_MODEL (default
# gemini-nano-banana-2.1, through the Interactions API) or IMAGE_OPENAI_MODEL (default
# gpt-image-2.5-sunburst, through the Image API; the aspect ratio becomes the nearest of its sizes).
# Saves the last image returned at the output path, or at <stem>-2.png, -3.png... when that path
# is taken. Prints where it saved and what the reader does next.
set -eu
[ $# -eq 2 ] || { echo "usage: generate.sh <aspect ratio> <output .png>   (the prompt on stdin)" >&2; exit 2; }
. "$(dirname -- "$0")/../../prompt.sh"
provider=${IMAGE_PROVIDER:-}
if [ -z "$provider" ]; then
  if [ -n "${GEMINI_API_KEY:-}" ]; then provider=gemini
  elif [ -n "${OPENAI_API_KEY:-}" ]; then provider=openai
  else echo "image-gen: neither GEMINI_API_KEY nor OPENAI_API_KEY is set; ask the user to export one and run this again" >&2; exit 1
  fi
fi
case $provider in
  gemini)
    [ -n "${GEMINI_API_KEY:-}" ] || { echo "image-gen: IMAGE_PROVIDER=gemini but GEMINI_API_KEY is not set; ask the user to export it and run this again" >&2; exit 1; }
    model=${IMAGE_GEMINI_MODEL:-gemini-nano-banana-2.1} ;;
  openai)
    [ -n "${OPENAI_API_KEY:-}" ] || { echo "image-gen: IMAGE_PROVIDER=openai but OPENAI_API_KEY is not set; ask the user to export it and run this again" >&2; exit 1; }
    model=${IMAGE_OPENAI_MODEL:-gpt-image-2.5-sunburst} ;;
  *) echo "image-gen: IMAGE_PROVIDER must be gemini or openai, not $provider" >&2; exit 2 ;;
esac
out=$2
stem=${out%.png}
n=2
while [ -e "$out" ]; do out=$stem-$n.png; n=$((n + 1)); done
res=$(mktemp)
trap 'rm -f "$res"' EXIT
# Into a file, not a variable: a large image's base64 runs to megabytes.
if [ "$provider" = gemini ]; then
  jq -n --arg model "$model" --arg ar "$1" --rawfile in /dev/stdin \
    '{model: $model, input: $in, response_format: {type: "image", mime_type: "image/png", aspect_ratio: $ar, image_size: "2K"}}' |
    curl -sS --max-time 300 -o "$res" \
    -H "x-goog-api-key: $GEMINI_API_KEY" -H 'Content-Type: application/json' -H 'Api-Revision: 2026-05-20' \
    -X POST --data-binary @- \
    https://generativelanguage.googleapis.com/v1beta/interactions || { echo "image-gen: $model failed: $(cat "$res")" >&2; exit 1; }
  [ "$(jq -r '.status // empty' "$res" 2>/dev/null)" = completed ] || { echo "image-gen: $model failed: $(head -c 2000 "$res")" >&2; exit 1; }
  data=$(jq -r '[.steps[]? | select(.type == "model_output") | .content[]? | select(.type == "image") | .data] | last // empty' "$res")
  [ -n "$data" ] || { echo "image-gen: $model returned no image: $(jq -c '[.steps[]? | .content[]? | select(.type == "text") | .text]' "$res")" >&2; exit 1; }
else
  w=${1%%:*} h=${1#*:}
  if [ "$w" -gt "$h" ]; then size=1536x1024; elif [ "$w" -lt "$h" ]; then size=1024x1536; else size=1024x1024; fi
  jq -n --arg model "$model" --arg size "$size" --rawfile in /dev/stdin \
    '{model: $model, prompt: $in, size: $size, output_format: "png", n: 1}' |
    curl -sS --max-time 300 -o "$res" \
    -H "Authorization: Bearer $OPENAI_API_KEY" -H 'Content-Type: application/json' \
    -X POST --data-binary @- \
    https://api.openai.com/v1/images/generations || { echo "image-gen: $model failed: $(cat "$res")" >&2; exit 1; }
  data=$(jq -r '.data[-1].b64_json // empty' "$res" 2>/dev/null)
  [ -n "$data" ] || { echo "image-gen: $model returned no image: $(head -c 2000 "$res")" >&2; exit 1; }
fi
mkdir -p "$(dirname -- "$out")"
printf '%s' "$data" | base64 -d > "$out"
prompt saved model="$model" out="$out"
