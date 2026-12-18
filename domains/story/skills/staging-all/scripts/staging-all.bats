#!/usr/bin/env bats
# refs.sh — the rules; fix.sh — the fix rules; save.sh — the record and the fix step.

setup() {
  DIR="$BATS_TEST_DIRNAME"
  work="$BATS_TEST_TMPDIR/work"
  mkdir -p "$work/story"
  cd "$work" || exit
  : > story/1.txt
}

@test "fix.sh prints the fix rules and the target file" {
  run sh "$DIR/fix.sh" story/1.txt
  [ "$status" -eq 0 ]
  [[ "$output" == *"Treat as a defect only"* ]]
  [[ "$output" == *"story/1.txt"* ]]
}

@test "fix.sh fails on a missing file" {
  run sh "$DIR/fix.sh" story/none.txt
  [ "$status" -eq 1 ]
}

@test "save.sh writes the record and points at fix.sh" {
  run sh "$DIR/save.sh" story/1.txt <<< "report"
  [ "$status" -eq 0 ]
  [ "$(cat "${lines[0]}")" = "report" ]
  [[ "$output" == *"/fix.sh"* ]]
  [[ "$output" != *"{fix}"* ]]
}

@test "refs.sh prints author-rules.md after the narration guard only when it exists" {
  mkdir .agents
  ln -s "$DIR/../../../refs" .agents/refs
  run sh "$DIR/../refs.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Narration Guards"* ]]
  [[ "$output" != *"# Author Rules"* ]]
  echo mine > author-rules.md
  run sh "$DIR/../refs.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Narration Guards"*"# Author Rules"*"mine" ]]
}

@test "refs.sh lists the given file's lines to judge" {
  printf '　空調が唸る。\n' > story/1.txt
  mkdir .agents
  ln -s "$DIR/../../../refs" .agents/refs
  run sh "$DIR/../refs.sh" story/1.txt
  [ "$status" -eq 0 ]
  [[ "$output" == *"Narration Guards"*"1:　空調が唸る。"* ]]
}

@test "files.sh lists the lines to judge for one file, leaving several to the agents" {
  printf '　空調が唸る。\n' > story/1.txt
  run sh "$DIR/files.sh" story
  [ "$status" -eq 0 ]
  [[ "$output" == *"1:　空調が唸る。"*"One file:"* ]]
  : > story/2.txt
  run sh "$DIR/files.sh" story
  [ "$status" -eq 0 ]
  [[ "$output" != *"空調"* ]]
  [[ "$output" == *'refs.sh "<its file>"'* ]]
}
