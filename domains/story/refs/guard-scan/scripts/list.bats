#!/usr/bin/env bats
# list.sh — the lines that call for a check, with the file left as it is.

setup() {
  LIST="$BATS_TEST_DIRNAME/list.sh"
  cd "$BATS_TEST_TMPDIR" || exit
  printf '　空調が唸る。\n　途方もなく広い。\n　返事はなかった。\n　低い声だった。\n　不安が募る。\n「空調を切れ」\n' > 010.txt
}

@test "list.sh --narration lists only what the narration guard judges" {
  run sh "$LIST" --narration 010.txt
  [ "$status" -eq 0 ]
  [[ "$output" == *"loaded guards"* ]]
  [ "$(printf '%s\n' "$output" | grep -E '^[0-9]+:' | cut -d: -f1 | tr '\n' ' ')" = "5 3 1 " ]
}

@test "list.sh lists every check without the instruction" {
  run sh "$LIST" 010.txt
  [ "$status" -eq 0 ]
  [[ "$output" == *"intensifier:"*"named feeling:"*"denial:"*"how a voice or sound sounds:"*"detail of the setting:"* ]]
  [[ "$output" != *"loaded guards"* ]]
}

@test "list.sh leaves the file alone even with author-format.sh" {
  echo 'echo changed > "$1"' > author-format.sh
  before=$(cat 010.txt)
  run sh "$LIST" --narration 010.txt
  [ "$status" -eq 0 ]
  [ "$(cat 010.txt)" = "$before" ]
}

@test "list.sh --narration prints nothing when no line calls for a check" {
  printf '　彼は頷いた。\n' > 010.txt
  run sh "$LIST" --narration 010.txt
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "list.sh fails on a missing file" {
  run sh "$LIST" none.txt
  [ "$status" -eq 1 ]
}
