#!/bin/sh
# Sourced by the skills that generate a model's reference images.
#   check_name <name>                     exits 2 unless it is lowercase ASCII, hyphenated
#   image <size> <output .png> [input]... sends the prompt on stdin to OpenAI, with the input images
#                                         when given, and saves the image it returns
# The model is IMAGE_OPENAI_MODEL (default gpt-image-2.6-sunburst).
check_name() {
  printf '%s' "$1" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$' || { echo "model images: the name must be lowercase ASCII, hyphenated: $1" >&2; exit 2; }
}

image() (
  size=$1 out=$2
  shift 2
  [ -n "${OPENAI_API_KEY:-}" ] || { echo "model images: OPENAI_API_KEY is not set; ask the user to export it and run this again" >&2; exit 1; }
  model=${IMAGE_OPENAI_MODEL:-gpt-image-2.6-sunburst}
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  jq -n --arg model "$model" --arg size "$size" --rawfile in /dev/stdin \
    '{model: $model, prompt: $in, size: $size, quality: "high", output_format: "png", n: 1}' > "$tmp/request"
  endpoint=generations
  for i in "$@"; do
    endpoint=edits
    case $i in
      *.png | *.PNG) mime=image/png ;;
      *.jpg | *.jpeg | *.JPG | *.JPEG) mime=image/jpeg ;;
      *.webp | *.WEBP) mime=image/webp ;;
      *) echo "model images: the image must be png, jpg or webp: $i" >&2; exit 2 ;;
    esac
    # Through files, not --arg: an image's base64 passes the exec argument limit.
    base64 < "$i" | tr -d '\n' > "$tmp/data"
    jq --arg mime "$mime" --rawfile d "$tmp/data" '.images += [{image_url: "data:\($mime);base64,\($d)"}]' "$tmp/request" > "$tmp/next"
    mv "$tmp/next" "$tmp/request"
  done
  curl -sS --max-time 300 -o "$tmp/response" \
    -H "Authorization: Bearer $OPENAI_API_KEY" -H 'Content-Type: application/json' \
    -X POST --data-binary "@$tmp/request" \
    "https://api.openai.com/v1/images/$endpoint" || { echo "model images: $model failed" >&2; exit 1; }
  jq -r '.data[-1].b64_json // empty' "$tmp/response" 2>/dev/null | base64 -d > "$tmp/image" || true
  [ -s "$tmp/image" ] || { echo "model images: $model returned no image: $(head -c 2000 "$tmp/response")" >&2; exit 1; }
  mkdir -p "$(dirname -- "$out")"
  mv "$tmp/image" "$out"
)
