#!/bin/sh
# Usage: turntable.sh <name> [front-left|left-back|back-right|right-front]...
# Makes the turntable video from the four views as four 4-second 720p quarter turns through fal's
# Veo 3.1 Lite, each between two of the views. Makes the quarters not there yet, and the named
# ones again; a quarter already submitted is waited for, not paid for twice.
# Writes under models/<name>/ref/: segments/<quarter>.mp4, turntable.mp4, frames/<degrees>.png
# every 30 degrees from the front toward the subject's left, and sheet.png, the frames in one image.
# Prints the paths and what the reader does next.
set -eu
[ $# -ge 1 ] || { echo "usage: turntable.sh <name> [front-left|left-back|back-right|right-front]..." >&2; exit 2; }
. "$(dirname -- "$0")/../../../refs/prompt.sh"
. "$(dirname -- "$0")/../../../refs/model/image.sh"
check_name "$1"
name=$1
shift
ref=models/$name/ref
seg=$ref/segments
quarters="front-left left-back back-right right-front"
for v in front left back right; do
  [ -f "$ref/$v.png" ] || { echo "turntable.sh: no $ref/$v.png; make the views first" >&2; exit 1; }
done
for q in "$@"; do
  case " $quarters " in *" $q "*) ;; *) echo "turntable.sh: no such quarter: $q" >&2; exit 2 ;; esac
done
[ -n "${FAL_KEY:-}" ] || { echo "turntable.sh: FAL_KEY is not set; ask the user to export it and run this again" >&2; exit 1; }
command -v ffmpeg >/dev/null || { echo "turntable.sh: ffmpeg not found; ask the user to install it and run this again" >&2; exit 1; }
mkdir -p "$seg"
for q in "$@"; do rm -f "$seg/$q.mp4"; done
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fal() { curl -sS --max-time 120 -H "Authorization: Key $FAL_KEY" "$@"; }

ratio=$(od -An -tu1 -j16 -N8 "$ref/front.png" | awk 'NF {print ($3 * 256 + $4 > $7 * 256 + $8) ? "16:9" : "9:16"}')
for q in $quarters; do
  [ ! -f "$seg/$q.mp4" ] && [ ! -f "$seg/$q.json" ] || continue
  for end in first last; do
    case $end in first) v=${q%-*} ;; last) v=${q#*-} ;; esac
    base64 < "$ref/$v.png" | tr -d '\n' > "$tmp/$end"
  done
  prompt orbit from="${q%-*}" to="${q#*-}" > "$tmp/prompt"
  jq -n --rawfile p "$tmp/prompt" --rawfile a "$tmp/first" --rawfile b "$tmp/last" --arg ratio "$ratio" \
    '{prompt: $p, first_frame_url: "data:image/png;base64,\($a)", last_frame_url: "data:image/png;base64,\($b)",
      negative_prompt: "subject moving, subject rotating, walking, blinking, morphing, zoom, cut, changing background, cast shadow",
      aspect_ratio: $ratio, duration: "4s", resolution: "720p", generate_audio: false}' > "$tmp/request"
  fal -o "$tmp/response" -H 'Content-Type: application/json' -X POST --data-binary "@$tmp/request" \
    https://queue.fal.run/fal-ai/veo3.1/lite/first-last-frame-to-video || { echo "turntable.sh: submitting $q failed; run this again" >&2; exit 1; }
  jq -e '.status_url and .response_url' "$tmp/response" >/dev/null 2>&1 || { echo "turntable.sh: $q was refused: $(head -c 2000 "$tmp/response")" >&2; exit 1; }
  mv "$tmp/response" "$seg/$q.json"
done

tries=0
for q in $quarters; do
  [ -f "$seg/$q.json" ] || continue
  while :; do
    fal -o "$tmp/status" "$(jq -r .status_url "$seg/$q.json")" || : > "$tmp/status"
    status=$(jq -r '.status // empty' "$tmp/status" 2>/dev/null || true)
    [ "$status" != COMPLETED ] || break
    tries=$((tries + 1))
    [ "$tries" -lt "${TURNAROUND_TRIES:-100}" ] || { echo "turntable.sh: $q is not done yet (${status:-$(head -c 500 "$tmp/status")}); run this again to go on waiting" >&2; exit 1; }
    sleep "${TURNAROUND_INTERVAL:-5}"
  done
  fal -o "$tmp/result" "$(jq -r .response_url "$seg/$q.json")" || { echo "turntable.sh: fetching $q failed; run this again" >&2; exit 1; }
  url=$(jq -r '.video.url // empty' "$tmp/result" 2>/dev/null || true)
  if [ -z "$url" ]; then
    rm "$seg/$q.json"
    echo "turntable.sh: $q failed: $(head -c 1000 "$tmp/status") $(head -c 1000 "$tmp/result")" >&2
    exit 1
  fi
  curl -sSfL --max-time 120 -o "$tmp/video" "$url" || { echo "turntable.sh: downloading $q failed; run this again" >&2; exit 1; }
  mv "$tmp/video" "$seg/$q.mp4"
  rm "$seg/$q.json"
done

# Beside the segments, since ffmpeg reads the names relative to the list.
for q in $quarters; do echo "file $q.mp4"; done > "$seg/list.txt"
ffmpeg -nostdin -v error -y -f concat -i "$seg/list.txt" -an -c:v libx264 -pix_fmt yuv420p "$ref/turntable.mp4"
rm -rf "$ref/frames"
mkdir -p "$ref/frames"
deg=0
for q in $quarters; do
  for t in 0 1.333 2.667; do
    ffmpeg -nostdin -v error -y -ss "$t" -i "$seg/$q.mp4" -frames:v 1 "$ref/frames/$(printf %03d "$deg").png"
    deg=$((deg + 30))
  done
done
ffmpeg -nostdin -v error -y -pattern_type glob -i "$ref/frames/*.png" -vf 'scale=iw/2:-2,tile=4x3' -frames:v 1 "$ref/sheet.png"
printf 'video\t%s\n' "$ref/turntable.mp4"
printf 'frames\t%s\n' "$ref/frames"
printf 'sheet\t%s\n' "$ref/sheet.png"
prompt turntable self="$(dirname -- "$0")" name="$name" video="$ref/turntable.mp4"
