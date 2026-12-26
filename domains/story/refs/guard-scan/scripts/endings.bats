#!/usr/bin/env bats
# endings.sh — runs of narration sentences on one ending and bare noun endings, listed; scan.sh lists them only beside author-rules.md.

setup() {
  ENDINGS="$BATS_TEST_DIRNAME/endings.sh"
  cd "$BATS_TEST_TMPDIR" || exit
}

@test "endings.sh lists four past endings in a row, each with its line, a voiced past and a past copula among them" {
  printf 'Memo: a.md\n\n　彼は立った。本を読んだ。\n　夜だった。\n　返事はなかった。\n　朝が来る。\n' > 010.txt
  run sh "$ENDINGS" 010.txt
  [ "$status" -eq 0 ]
  [ "$output" = "$(printf '4 sentences in a row ending on た:\n3:彼は立った。\n3:本を読んだ。\n4:夜だった。\n5:返事はなかった。')" ]
}

@test "endings.sh keeps an adjective apart from a verb and takes both copulas as one" {
  printf '　風が冷たい。\n　誰もいない。\n　朝が来る。\n　鳥が鳴く。\n　罠だ。\n　答えである。\n　嘘なんだ。\n　夢だ。\n' > 010.txt
  run sh "$ENDINGS" 010.txt
  [ "${lines[0]}" = "4 sentences in a row ending on だ or である:" ]
  [ "${#lines[@]}" -eq 5 ]
}

@test "endings.sh breaks a run at dialogue and at a separator, and lists no three in a row" {
  printf '　立った。\n　見た。\n「行った。」\n　来た。\n　寝た。\n\n*\n\n　起きた。\n　食べた。\n　出た。\n' > 010.txt
  run sh "$ENDINGS" 010.txt
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "endings.sh lists a bare noun ending through ―― and ruby, not dialogue" {
  printf '　遠いサイレン――。\n　白い|塔《とう》。\n「静かな夜。」\n　夜が明ける。\n' > 010.txt
  run sh "$ENDINGS" 010.txt
  [ "$output" = "$(printf 'bare noun ending:\n1:遠いサイレン――。\n2:白い塔。')" ]
}

@test "endings.sh fails on a missing file" {
  run sh "$ENDINGS" none.txt
  [ "$status" -eq 1 ]
}

@test "scan.sh lists the endings only when author-rules.md exists" {
  printf '　静かな夜。\n' > 010.txt
  run sh "$BATS_TEST_DIRNAME/scan.sh" 010.txt
  [[ "$output" != *"bare noun ending"* ]]
  echo '- Never end narration on a bare noun' > author-rules.md
  run sh "$BATS_TEST_DIRNAME/scan.sh" 010.txt
  [ "$status" -eq 0 ]
  [[ "$output" == *"bare noun ending:"*"1:静かな夜。"* ]]
}
