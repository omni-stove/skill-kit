#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031 # each @test runs in its own subshell, and run sets $output afresh in each
# source.sh — the parts checked, the start or the ask; chapter.sh — the request to Gemini
# through a stub curl, one chapter a run, then the revising step; check.sh — the spoken lines
# of a script the chapter lacks.

setup() {
  SOURCE="$BATS_TEST_DIRNAME/source.sh"
  CHAPTER="$BATS_TEST_DIRNAME/chapter.sh"
  CHECK="$BATS_TEST_DIRNAME/check.sh"
  work="$BATS_TEST_TMPDIR/work"
  mkdir -p "$work/story/rewrite/script" "$work/bin"
  cd "$work" || exit
  printf 'あいう\nえお\nかきくけ\n' > story/1.txt
  printf 'story/1.txt\t1\t2\t港 の朝\nstory/1.txt\t3\t3\t夜\n' > story/rewrite/.chapters.tsv
  printf '全体プロット\n' > story/rewrite/plot.md
  printf 'A「行こう」\n' > story/rewrite/script/1.md
  printf 'B「うん」\n' > story/rewrite/script/2.md
  cat > bin/curl <<'STUB'
#!/bin/sh
cat > request.json
cat response.json
STUB
  chmod +x bin/curl
  PATH="$work/bin:$PATH"
  export GEMINI_API_KEY=k
}

reply() {
  jq -n --arg t "$1" --arg s "${2:-completed}" '{status: $s, steps: [{type: "thought"}, {type: "model_output", content: [{type: "text", text: $t}]}]}' > response.json
}

@test "source.sh drafts the first chapter from the plot, at the original chapter's length" {
  reply '一章の文'
  run sh "$SOURCE" story/rewrite/
  [ "$status" -eq 0 ]
  [ "$(cat story/rewrite/draft/1.txt)" = '一章の文' ]
  [ ! -e story/rewrite/draft/2.txt ]
  [ "$(jq -r .model request.json)" = gemini-4-neon ]
  input=$(jq -r .input request.json)
  [[ "$input" == *'chapter 1, "港 の朝"'*"about 5字"*"全体プロット"* ]]
  [[ "$input" != *"# The story so far"* ]]
  [[ "$output" == "Run "*'chapter.sh "story/rewrite"'* ]]
}

@test "source.sh finds the directory from a file in it and from the story" {
  for given in story story/1.txt story/rewrite/plot.md story/rewrite/script story/rewrite/script/1.md; do
    rm -rf story/rewrite/draft
    reply 'x'
    run sh "$SOURCE" "$given"
    [ "$status" -eq 0 ]
    [ -s story/rewrite/draft/1.txt ]
  done
}

@test "source.sh asks when an earlier run left chapters, and calls nothing" {
  mkdir story/rewrite/draft
  echo x > story/rewrite/draft/1.txt
  echo x > story/rewrite/1.txt
  run sh "$SOURCE" story/rewrite
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "Exists: story/rewrite/draft/1.txt" ]
  [ "${lines[1]}" = "Exists: story/rewrite/1.txt" ]
  [[ "$output" == *"write every chapter afresh"* ]]
  [ ! -e request.json ]
}

@test "source.sh names what is missing" {
  rm story/rewrite/plot.md story/rewrite/script/2.md
  run sh "$SOURCE" story/rewrite
  [ "$status" -eq 1 ]
  [[ "$output" == *"lacks plot.md script/2.md;"* ]]
  run sh "$SOURCE" bin
  [ "$status" -eq 1 ]
  [[ "$output" == *"lacks .chapters.tsv plot.md;"* ]]
}

@test "chapter.sh sends the chapters so far, the revised one over its draft, then leads to revising" {
  mkdir story/rewrite/draft
  echo '下書き' > story/rewrite/draft/1.txt
  echo '直した章' > story/rewrite/1.txt
  reply '二章の文'
  run sh "$CHAPTER" story/rewrite
  [ "$status" -eq 0 ]
  input=$(jq -r .input request.json)
  [[ "$input" == *'chapter 2, "夜"'*"# The story so far"*"直した章"* ]]
  [[ "$input" != *"下書き"* ]]
  [ "${lines[0]}" = "$(printf 'story/rewrite/draft/2.txt\tstory/rewrite/script/2.md\tstory/rewrite/2.txt')" ]
  [[ "$output" == *"Launch one Agent per line"*"story/rewrite/1.txt to story/rewrite/2.txt written"* ]]
}

@test "chapter.sh gives the hand-off alone, with no call, once every chapter is there" {
  echo x > story/rewrite/1.txt
  echo x > story/rewrite/2.txt
  run sh "$CHAPTER" story/rewrite
  [ "$status" -eq 0 ]
  [[ "$output" == "Reply with the hand-off alone:"* ]]
  [ ! -e request.json ]
}

@test "chapter.sh leaves the length out when the original story is gone" {
  rm story/1.txt
  reply 'x'
  run sh "$CHAPTER" story/rewrite
  [ "$status" -eq 0 ]
  [[ "$(jq -r .input request.json)" != *"Aim for about"* ]]
}

@test "chapter.sh saves nothing from a reply cut short or without text, or without the key" {
  reply '途中' incomplete
  run sh "$CHAPTER" story/rewrite
  [ "$status" -eq 1 ]
  reply ''
  run sh "$CHAPTER" story/rewrite
  [ "$status" -eq 1 ]
  run env -u GEMINI_API_KEY sh "$CHAPTER" story/rewrite
  [ "$status" -eq 1 ]
  [[ "$output" == *"GEMINI_API_KEY is not set"* ]]
  [ ! -e story/rewrite/draft/1.txt ]
}

@test "check.sh prints each spoken line the chapter lacks, not the quotes in acts and roles" {
  printf '> top「x」\n\n## 港「y」\nA「行こう」\n- B「うん」\n(「看板」を見る)\n- [「看板」の説明]\nB「うん」\n' > s.md
  printf '「行こうよ」\n「うん」\n' > c.txt
  run sh "$CHECK" c.txt s.md
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "4:「行こう」" ]
  [ "${lines[1]}" = "8:「うん」" ]
  [[ "${lines[2]}" == "Add each line above to c.txt"* ]]
  printf '「行こう」\n「うん」\n「うん」\n' > c.txt
  run sh "$CHECK" c.txt s.md
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "check.sh fails without the chapter" {
  run sh "$CHECK" none.txt story/rewrite/script/1.md
  [ "$status" -eq 1 ]
}
