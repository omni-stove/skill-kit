#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031 # each @test runs in its own subshell
# sheet.sh, split.sh, view.sh and turntable.sh through a stub curl, uv and ffmpeg: the requests sent,
# where the results are saved, what a new sheet or view throws away, and resuming a video already
# submitted. split.py itself needs packages uv fetches and is not run here.

setup() {
  DIR="$BATS_TEST_DIRNAME"
  work="$BATS_TEST_TMPDIR/work"
  mkdir -p "$work/bin"
  cd "$work" || exit
  # A PNG header alone: 720 wide, 1280 high.
  printf '\211PNG\r\n\032\n\0\0\0\rIHDR\0\0\002\320\0\0\005\0' > tall.png
  jq -n --arg d "$(base64 < tall.png | tr -d '\n')" '{data: [{b64_json: $d}]}' > image.json
  cat > bin/curl <<'STUB'
#!/bin/sh
out= data= url=
while [ $# -gt 0 ]; do
  case $1 in
    -o) out=$2; shift ;;
    --data-binary) data=${2#@}; shift ;;
    https://*) url=$1 ;;
  esac
  shift
done
echo "$url" >> urls
[ -z "$data" ] || cp "$data" "request-$(ls request-* 2>/dev/null | wc -l | tr -d ' ').json"
case $url in
  *api.openai.com*) cp image.json "$out" ;;
  *first-last-frame*) echo '{"request_id": "r", "status_url": "https://q/status", "response_url": "https://q/result"}' > "$out" ;;
  */status) cat status.json > "$out" ;;
  */result) cat result.json > "$out" ;;
  *) echo VIDEO > "$out" ;;
esac
STUB
  cat > bin/ffmpeg <<'STUB'
#!/bin/sh
for a in "$@"; do last=$a; done
echo out > "$last"
STUB
  # find prints a shape; cut writes the views named, as split.py does.
  cat > bin/uv <<'STUB'
#!/bin/sh
shift 4
case $1 in
  find) printf 'shape\t1\t0%%\n'; echo n > "$3" ;;
  cut) dir=$3; shift 3; [ ! -e fail ] || exit 1; for v in "$@"; do cp tall.png "$dir/${v%%=*}.png"; done ;;
esac
STUB
  printf '[tools]\nuv = "0"\n' > mise.toml
  chmod +x bin/curl bin/ffmpeg bin/uv
  PATH="$work/bin:$PATH"
  echo '{"status": "COMPLETED"}' > status.json
  echo '{"video": {"url": "https://cdn/v.mp4"}}' > result.json
  export OPENAI_API_KEY=k FAL_KEY=k TURNAROUND_INTERVAL=0 TURNAROUND_TRIES=2
  unset IMAGE_OPENAI_MODEL
  ref=models/cup/ref
}

views() { mkdir -p "$ref"; for v in front left back right; do cp tall.png "$ref/$v.png"; done; }

@test "check.sh is silent with everything there, and names what is missing" {
  run sh "$DIR/check.sh"
  [ "$status" -eq 0 ] && [ -z "$output" ]
  FAL_KEY='' run sh "$DIR/check.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"missing"*"FAL_KEY"* ]]
}

@test "sheet.sh draws six views on one sheet and numbers its shapes" {
  run sh "$DIR/sheet.sh" cup tall quarter <<< 'a cup'
  [ "$status" -eq 0 ]
  cmp tall.png "$ref/views.png"
  [[ "$(cat urls)" == *images/generations ]]
  [ "$(jq -r .size request-0.json)" = 2160x2560 ]
  [ "$(jq -r .model request-0.json)" = gpt-image-2.6-sunburst ]
  [[ "$(jq -r .prompt request-0.json)" == *"The subject: a cup"*"eighth of a turn"* ]]
  [[ "$output" == *"shape"*"numbered.png"*"split.sh cup"*"quarter=<number>"* ]]
}

@test "sheet.sh edits the user's image when given, and puts an earlier sheet aside" {
  mkdir -p "$ref"; echo old > "$ref/views.png"
  run sh "$DIR/sheet.sh" cup wide bottom tall.png <<< 'a cup'
  [ "$status" -eq 0 ]
  [[ "$(cat urls)" == *images/edits ]]
  [ "$(jq -r '.images[0].image_url' request-0.json)" = "data:image/png;base64,$(base64 < tall.png | tr -d '\n')" ]
  [[ "$(jq -r .prompt request-0.json)" == *"straight below"* ]]
  [ "$(cat "$ref/old/views-1.png")" = old ]
}

@test "sheet.sh keeps the earlier sheet when no image comes back" {
  mkdir -p "$ref"; echo old > "$ref/views.png"
  echo '{"error": {"message": "refused"}}' > image.json
  run sh "$DIR/sheet.sh" cup tall quarter <<< p
  [ "$status" -eq 1 ]
  [[ "$output" == *refused* ]]
  [ "$(cat "$ref/views.png")" = old ]
}

@test "sheet.sh pays for nothing on a bad argument, a missing key or without uv" {
  run sh "$DIR/sheet.sh" ../cup tall quarter <<< p
  [ "$status" -eq 2 ]
  run sh "$DIR/sheet.sh" cup square quarter <<< p
  [ "$status" -eq 2 ]
  OPENAI_API_KEY='' run sh "$DIR/sheet.sh" cup tall quarter <<< p
  [ "$status" -eq 1 ]
  [[ "$output" == *"OPENAI_API_KEY is not set"* ]]
  : > mise.toml
  run sh "$DIR/sheet.sh" cup tall quarter <<< p
  [ "$status" -eq 1 ]
  [[ "$output" == *"uv is not listed"* ]]
  [ ! -e urls ]
}

@test "split.sh replaces every view, names the missing ones and drops the old video" {
  views
  cp tall.png "$ref/views.png"
  mkdir -p "$ref/segments" "$ref/frames"
  touch "$ref/segments/left-back.mp4" "$ref/turntable.mp4"
  run sh "$DIR/split.sh" cup front=1 left=2+7 back=3 top=4
  [ "$status" -eq 0 ]
  [[ "$output" == *"missing"*"right"*"view.sh cup"* ]]
  [ -f "$ref/top.png" ] && [ ! -e "$ref/right.png" ] && [ -f "$ref/old/right-1.png" ]
  [ ! -e "$ref/turntable.mp4" ] && [ ! -e "$ref/segments/left-back.mp4" ] && [ ! -e "$ref/cut" ]
}

@test "split.sh keeps the views when the cut fails" {
  views
  cp tall.png "$ref/views.png"
  touch fail
  run sh "$DIR/split.sh" cup front=9
  [ "$status" -eq 1 ]
  [ -f "$ref/left.png" ] && [ ! -e "$ref/old" ] && [ ! -e "$ref/cut" ]
}

@test "view.sh remakes one view with the correction and drops only the quarters it touches" {
  views
  mkdir -p "$ref/segments"
  touch "$ref/segments/front-left.mp4" "$ref/segments/back-right.mp4"
  run sh "$DIR/view.sh" cup right 'add the handle'
  [ "$status" -eq 0 ]
  [ "$(jq -r .size request-0.json)" = 720x1280 ]
  [ "$(jq '.images | length' request-0.json)" -eq 3 ]
  [[ "$(jq -r .prompt request-0.json)" == *"right edge"*"add the handle"* ]]
  [ -f "$ref/old/right-1.png" ] && [ -f "$ref/right.png" ]
  [ -f "$ref/segments/front-left.mp4" ] && [ ! -e "$ref/segments/back-right.mp4" ]
}

@test "view.sh remakes the top view without touching the video" {
  views
  cp tall.png "$ref/top.png"
  mkdir -p "$ref/segments" "$ref/frames"
  touch "$ref/segments/front-left.mp4" "$ref/turntable.mp4"
  run sh "$DIR/view.sh" cup top
  [ "$status" -eq 0 ]
  [ -f "$ref/old/top-1.png" ] && [ -f "$ref/turntable.mp4" ] && [ -f "$ref/segments/front-left.mp4" ] && [ -d "$ref/frames" ]
}

@test "turntable.sh makes four silent 4-second 720p quarters and twelve frames" {
  views
  run sh "$DIR/turntable.sh" cup
  [ "$status" -eq 0 ]
  [ "$(grep -c first-last-frame urls)" -eq 4 ]
  [ "$(jq -r '[.duration, .resolution, .aspect_ratio, .generate_audio] | join(" ")' request-0.json)" = "4s 720p 9:16 false" ]
  [ "$(find "$ref/frames" -name '*.png' | wc -l)" -eq 12 ]
  [ -f "$ref/frames/330.png" ] && [ -f "$ref/turntable.mp4" ] && [ -f "$ref/sheet.png" ]
  [ "$(find "$ref/segments" -name '*.json' | wc -l)" -eq 0 ]
}

@test "turntable.sh waits for submitted quarters on a rerun instead of paying again" {
  views
  echo '{"status": "IN_PROGRESS"}' > status.json
  run sh "$DIR/turntable.sh" cup
  [ "$status" -eq 1 ]
  [[ "$output" == *"run this again"* ]]
  echo '{"status": "COMPLETED"}' > status.json
  run sh "$DIR/turntable.sh" cup
  [ "$status" -eq 0 ]
  [ "$(grep -c first-last-frame urls)" -eq 4 ]
}

@test "turntable.sh remakes only the named quarter" {
  views
  sh "$DIR/turntable.sh" cup
  run sh "$DIR/turntable.sh" cup left-back
  [ "$status" -eq 0 ]
  [ "$(grep -c first-last-frame urls)" -eq 5 ]
}

@test "turntable.sh reports a failed quarter and lets it be submitted again" {
  views
  echo '{"status": "COMPLETED", "error": "content policy"}' > status.json
  echo '{}' > result.json
  run sh "$DIR/turntable.sh" cup
  [ "$status" -eq 1 ]
  [[ "$output" == *"front-left failed"*"content policy"* ]]
  [ ! -e "$ref/segments/front-left.json" ]
}

@test "turntable.sh submits nothing without a view or the key" {
  views
  FAL_KEY='' run sh "$DIR/turntable.sh" cup
  [ "$status" -eq 1 ]
  rm "$ref/back.png"
  run sh "$DIR/turntable.sh" cup
  [ "$status" -eq 1 ]
  [ ! -e urls ]
}
