#!/usr/bin/env bats
# key.sh by which API key is set; generate.sh through a stub curl: the provider picked from the
# keys and IMAGE_PROVIDER, the request sent, the image decoded to the output path or a free -N
# path beside it, and the failures.

setup() {
  DIR="$BATS_TEST_DIRNAME"
  work="$BATS_TEST_TMPDIR/work"
  mkdir -p "$work/bin"
  cd "$work" || exit
  cat > bin/curl <<'STUB'
#!/bin/sh
cat > request.json
for a in "$@"; do case $a in https://*) echo "$a" > url; esac; done
while [ $# -gt 0 ]; do [ "$1" = -o ] && { cp response.json "$2"; exit 0; }; shift; done
STUB
  chmod +x bin/curl
  PATH="$work/bin:$PATH"
  unset GEMINI_API_KEY OPENAI_API_KEY IMAGE_PROVIDER IMAGE_GEMINI_MODEL IMAGE_OPENAI_MODEL
}

gemini_image() {
  jq -n --arg d "$(printf '%s' "$1" | base64)" '{status: "completed", steps: [{type: "thought"}, {type: "model_output", content: [{type: "text", text: "here"}, {type: "image", data: $d}]}]}' > response.json
}

openai_image() {
  jq -n --arg d "$(printf '%s' "$1" | base64)" '{data: [{b64_json: $d}]}' > response.json
}

@test "key.sh says to build the prompt alone without a key, and how to generate with either" {
  run sh "$DIR/key.sh"
  [[ "$output" == *"Neither"* ]]
  GEMINI_API_KEY=k run sh "$DIR/key.sh"
  [[ "$output" == *"generate.sh"* ]]
  OPENAI_API_KEY=k run sh "$DIR/key.sh"
  [[ "$output" == *"generate.sh"* ]]
}

@test "generate.sh sends the prompt to Gemini and saves the image" {
  gemini_image PNGDATA
  GEMINI_API_KEY=k run sh "$DIR/generate.sh" 9:16 images/tachie/alice.png <<< 'a girl standing'
  [ "$status" -eq 0 ]
  [ "$(cat images/tachie/alice.png)" = PNGDATA ]
  [[ "$(cat url)" == *generativelanguage* ]]
  [ "$(jq -r .input request.json)" = 'a girl standing' ]
  [ "$(jq -r .model request.json)" = gemini-nano-banana-2.1 ]
  [ "$(jq -r .response_format.aspect_ratio request.json)" = 9:16 ]
  [[ "$output" == *"saved images/tachie/alice.png"* ]]
}

@test "generate.sh sends the prompt to OpenAI with the nearest size when only its key is set" {
  openai_image WIDE
  OPENAI_API_KEY=k run sh "$DIR/generate.sh" 16:9 images/background/town.png <<< 'a town'
  [ "$status" -eq 0 ]
  [ "$(cat images/background/town.png)" = WIDE ]
  [[ "$(cat url)" == *api.openai.com* ]]
  [ "$(jq -r .prompt request.json)" = 'a town' ]
  [ "$(jq -r .model request.json)" = gpt-image-2.5-sunburst ]
  [ "$(jq -r .size request.json)" = 1536x1024 ]
  OPENAI_API_KEY=k run sh "$DIR/generate.sh" 9:16 tall.png <<< p
  [ "$(jq -r .size request.json)" = 1024x1536 ]
}

@test "generate.sh picks Gemini when both keys are set, and OpenAI when IMAGE_PROVIDER says so" {
  gemini_image G
  GEMINI_API_KEY=k OPENAI_API_KEY=k run sh "$DIR/generate.sh" 1:1 a.png <<< p
  [[ "$(cat url)" == *generativelanguage* ]]
  openai_image O
  GEMINI_API_KEY=k OPENAI_API_KEY=k IMAGE_PROVIDER=openai IMAGE_OPENAI_MODEL=m run sh "$DIR/generate.sh" 1:1 b.png <<< p
  [ "$status" -eq 0 ]
  [ "$(cat b.png)" = O ]
  [ "$(jq -r .model request.json)" = m ]
  [ "$(jq -r .size request.json)" = 1024x1024 ]
}

@test "generate.sh saves beside a taken path instead of over it" {
  gemini_image NEW
  mkdir -p images/tachie
  echo old > images/tachie/alice.png
  echo old > images/tachie/alice-2.png
  GEMINI_API_KEY=k IMAGE_GEMINI_MODEL=m run sh "$DIR/generate.sh" 9:16 images/tachie/alice.png <<< p
  [ "$status" -eq 0 ]
  [ "$(cat images/tachie/alice.png)" = old ]
  [ "$(cat images/tachie/alice-3.png)" = NEW ]
  [ "$(jq -r .model request.json)" = m ]
}

@test "generate.sh fails without a key, without an image, and on a failed status" {
  run sh "$DIR/generate.sh" 1:1 out.png <<< p
  [ "$status" -eq 1 ]
  [[ "$output" == *"neither GEMINI_API_KEY nor OPENAI_API_KEY"* ]]
  OPENAI_API_KEY=k IMAGE_PROVIDER=gemini run sh "$DIR/generate.sh" 1:1 out.png <<< p
  [ "$status" -eq 1 ]
  [[ "$output" == *"GEMINI_API_KEY is not set"* ]]
  jq -n '{status: "completed", steps: [{type: "model_output", content: [{type: "text", text: "refused"}]}]}' > response.json
  GEMINI_API_KEY=k run sh "$DIR/generate.sh" 1:1 out.png <<< p
  [ "$status" -eq 1 ]
  [[ "$output" == *"no image"*"refused"* ]]
  echo '{"status": "failed"}' > response.json
  GEMINI_API_KEY=k run sh "$DIR/generate.sh" 1:1 out.png <<< p
  [ "$status" -eq 1 ]
  echo '{"error": {"message": "bad prompt"}}' > response.json
  OPENAI_API_KEY=k run sh "$DIR/generate.sh" 1:1 out.png <<< p
  [ "$status" -eq 1 ]
  [[ "$output" == *"bad prompt"* ]]
  [ ! -e out.png ]
}
