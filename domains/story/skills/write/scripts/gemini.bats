#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031 # each @test runs in its own subshell, and run sets $output afresh in each
# source.sh with GEMINI_API_KEY set — gemini.sh run, or named after the ask; gemini.sh — the plot sent with prompts/system.txt through a stub curl, the reply written to the output file, then the checks over it.

setup() {
  SOURCE="$BATS_TEST_DIRNAME/source.sh"
  export GEMINI_API_KEY=k
  unset WRITE_GEMINI_MODEL
  work="$BATS_TEST_TMPDIR/work"
  mkdir -p "$work/story/plot" "$work/bin"
  cd "$work" || exit
  printf 'プロット本文\n' > story/plot/010-arrival.md
  mkdir -p .agents/refs
  for r in japanese-web-novel-sentence-guard japanese-web-novel-narration-guard; do echo "$r" > ".agents/refs/$r.md"; done
  echo override > .agents/refs/author-override.md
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

@test "source.sh sends the plot with the system instruction and writes the reply to the output file" {
  reply '　俺は扉を開けた。'
  run sh "$SOURCE" story/plot/010-arrival.md
  [ "$status" -eq 0 ]
  [ "$(cat story/010.txt)" = '　俺は扉を開けた。' ]
  [ "$(jq -r .input request.json)" = 'プロット本文' ]
  [ "$(jq -r .model request.json)" = gemini-4-neon ]
  [ "$(jq -r .system_instruction request.json)" = "$(cat "$BATS_TEST_DIRNAME/../prompts/system.txt")" ]
  [[ "$output" == *"gemini-4-neon wrote story/010.txt, the output file"*"japanese-web-novel-narration-guard"* ]]
}

@test "source.sh prints author-rules.md after the guards only when it exists, and sends it nowhere" {
  reply 'x'
  echo mine > author-rules.md
  run sh "$SOURCE" story/plot/010-arrival.md
  [[ "$output" == *narration-guard*override*mine* ]]
  [[ "$(cat request.json)" != *mine* ]]
}

@test "source.sh prints the checks over the reply with its flagged lines, then the hand-off" {
  reply '　彼は知っていたのだ。
　返事はなかった。'
  run sh "$SOURCE" story/plot/010-arrival.md
  [ "$status" -eq 0 ]
  [ "$(printf '%s\n' "$output" | grep -c '^Read the whole output file')" -eq 1 ]
  [[ "$output" == *"Hold for the hand-off"*"Cut whole each narration sentence"*"Where the same wording appears twice"*"1:"*"知っていたのだ。"*"2:"*"返事はなかった。"*"[Output file] complete."* ]]
}

@test "source.sh takes the model from WRITE_GEMINI_MODEL" {
  reply 'x'
  WRITE_GEMINI_MODEL=gemini-4-argon run sh "$SOURCE" story/plot/010-arrival.md
  [ "$(jq -r .model request.json)" = gemini-4-argon ]
}

@test "source.sh has Gemini write plot.md to index.txt" {
  reply 'x'
  printf 'p\n' > story/plot.md
  run sh "$SOURCE" story/plot.md
  [ -f story/index.txt ]
}

@test "source.sh asks before Gemini overwrites the output, sending nothing" {
  echo old > story/010.txt
  run sh "$SOURCE" story/plot/010-arrival.md
  [ "$status" -eq 0 ]
  [[ "$output" == *'Ask "Overwrite it?"'*'gemini.sh "story/plot/010-arrival.md" "story/010.txt" with a 10-minute timeout'* ]]
  [[ "$output" != *"Write every Scene"* ]]
  [ ! -e request.json ]
  [ "$(cat story/010.txt)" = old ]
}

@test "gemini.sh overwrites the output" {
  reply 'new'
  echo old > story/010.txt
  run sh "$BATS_TEST_DIRNAME/gemini.sh" story/plot/010-arrival.md story/010.txt
  [ "$status" -eq 0 ]
  [ "$(cat story/010.txt)" = new ]
}

@test "source.sh revises a story file without Gemini" {
  echo old > story/010.txt
  run sh "$SOURCE" story/010.txt
  [[ "$output" == *"revise it"* ]]
  [ ! -e request.json ]
}

@test "source.sh has the caller write when GEMINI_API_KEY is empty" {
  GEMINI_API_KEY='' run sh "$SOURCE" story/plot/010-arrival.md
  [ "$status" -eq 0 ]
  [[ "$output" == *"Write every Scene"* ]]
  [ ! -e request.json ]
}

@test "source.sh fails and writes nothing when the call does not complete" {
  echo '{"error": {"message": "model not found"}}' > response.json
  run sh "$SOURCE" story/plot/010-arrival.md
  [ "$status" -eq 1 ]
  [[ "$output" == *"model not found"*"env -u GEMINI_API_KEY"*'source.sh "story/plot/010-arrival.md"'* ]]
  [ ! -e story/010.txt ]
}
