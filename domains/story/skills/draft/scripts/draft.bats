#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031 # each @test runs in its own subshell, and run sets $output afresh in each
# source.sh — the start or the ask before overwriting; neon.sh — the request to Gemini through a stub curl and the reply appended to the draft; finish.sh — the record removed and the hand-off.

setup() {
  SOURCE="$BATS_TEST_DIRNAME/source.sh"
  NEON="$BATS_TEST_DIRNAME/neon.sh"
  FINISH="$BATS_TEST_DIRNAME/finish.sh"
  work="$BATS_TEST_TMPDIR/work"
  mkdir -p "$work/story" "$work/bin"
  cd "$work" || exit
  printf 'ざっくりプロット\n' > story/outline.md
  cat > bin/curl <<'STUB'
#!/bin/sh
cat > request.json
cat response.json
STUB
  chmod +x bin/curl
  PATH="$work/bin:$PATH"
}

reply() {
  jq -n --arg t "$1" '{status: "completed", steps: [{type: "thought"}, {type: "model_output", content: [{type: "text", text: $t}]}]}' > response.json
}

@test "source.sh starts the draft in draft/<stem>.txt from the plot alone" {
  reply '　一行目
　二行目'
  GEMINI_API_KEY=k run sh "$SOURCE" story/outline.md
  [ "$status" -eq 0 ]
  [ "$(cat draft/outline.txt)" = "$(printf '　一行目\n　二行目')" ]
  [ "$(jq -r .model request.json)" = gemini-4-neon ]
  [[ "$(jq -r .input request.json)" == *"Write the whole story"*"ざっくりプロット" ]]
  [[ "$output" == *"Read lines 1-2 of draft/outline.txt"*"draft/.outline.events.md"* ]]
}

@test "source.sh asks before overwriting an existing draft and calls nothing" {
  mkdir draft
  : > draft/outline.txt
  GEMINI_API_KEY=k run sh "$SOURCE" story/outline.md
  [ "$status" -eq 0 ]
  [[ "$output" == *'Overwrite it?'*'neon.sh --new "story/outline.md"'* ]]
  [ ! -e request.json ]
}

@test "neon.sh --new replaces the draft and clears an earlier record" {
  mkdir draft
  printf '古い\n' > draft/outline.txt
  printf '古い\n' > draft/.outline.events.md
  reply '新しい'
  GEMINI_API_KEY=k run sh "$NEON" --new story/outline.md
  [ "$status" -eq 0 ]
  [ "$(cat draft/outline.txt)" = '新しい' ]
  [ ! -e draft/.outline.events.md ]
}

@test "neon.sh sends the plot and the story so far, and appends the reply" {
  mkdir draft
  printf '前半\n' > draft/outline.txt
  printf '港で出会う\n' > draft/.outline.events.md
  reply '後半'
  GEMINI_API_KEY=k run sh "$NEON" story/outline.md
  [ "$status" -eq 0 ]
  [ "$(cat draft/outline.txt)" = "$(printf '前半\n後半')" ]
  [[ "$(jq -r .input request.json)" == *"Continue"*"ざっくりプロット"*"港で出会う" ]]
  [[ "$output" == *"Read lines 2-2 of draft/outline.txt"* ]]
}

@test "neon.sh keeps a reply cut short of completion" {
  jq -n '{status: "incomplete", steps: [{type: "model_output", content: [{type: "text", text: "途中"}]}]}' > response.json
  GEMINI_API_KEY=k run sh "$NEON" --new story/outline.md
  [ "$status" -eq 0 ]
  [ "$(cat draft/outline.txt)" = '途中' ]
}

@test "neon.sh refuses to continue without the story so far" {
  reply 'x'
  GEMINI_API_KEY=k run sh "$NEON" story/outline.md
  [ "$status" -eq 1 ]
  [[ "$output" == *"save the story so far there"* ]]
  [ ! -e request.json ]
}

@test "neon.sh takes the model from DRAFT_GEMINI_MODEL" {
  reply 'x'
  DRAFT_GEMINI_MODEL=gemini-4-argon GEMINI_API_KEY=k run sh "$NEON" --new story/outline.md
  [ "$(jq -r .model request.json)" = gemini-4-argon ]
}

@test "neon.sh fails without GEMINI_API_KEY" {
  run env -u GEMINI_API_KEY sh "$NEON" --new story/outline.md
  [ "$status" -eq 1 ]
  [[ "$output" == *"GEMINI_API_KEY is not set"* ]]
}

@test "neon.sh fails and writes nothing when no text comes back" {
  echo '{"error": {"message": "model not found"}}' > response.json
  GEMINI_API_KEY=k run sh "$NEON" --new story/outline.md
  [ "$status" -eq 1 ]
  [[ "$output" == *"model not found"* ]]
  [ ! -e draft/outline.txt ]
}

@test "finish.sh removes the record and prints the hand-off" {
  mkdir draft
  : > draft/outline.txt
  : > draft/.outline.events.md
  run sh "$FINISH" story/outline.md
  [ "$status" -eq 0 ]
  [ ! -e draft/.outline.events.md ]
  [[ "$output" == *"draft/outline.txt written. Point out what is wrong"* ]]
}
