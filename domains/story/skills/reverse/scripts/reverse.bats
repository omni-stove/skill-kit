#!/usr/bin/env bats
# story.sh — the story files, what an earlier run left and the plot step; chapters.sh — the
# chapter list checked, and the scripts still to write; check.sh — the quotes of a chapter
# the script file lacks, and the instruction on top of it.

setup() {
  STORY="$BATS_TEST_DIRNAME/story.sh"
  CHAPTERS="$BATS_TEST_DIRNAME/chapters.sh"
  CHECK="$BATS_TEST_DIRNAME/check.sh"
  work="$BATS_TEST_TMPDIR/work"
  mkdir -p "$work/story"
  cd "$work" || exit
  printf '　朝、港。\n「行こう」\n「うん」\n　彼は「港町」を見て「うん」と言う。\n' > story/1.txt
}

@test "story.sh lists a directory in natural order without the synopsis, with the whole length" {
  cp story/1.txt story/10.txt
  cp story/1.txt story/2.txt
  : > story/synopsis.txt
  run sh "$STORY" story/
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "$(printf 'story/1.txt\t4')" ]
  [ "${lines[1]}" = "$(printf 'story/2.txt\t4')" ]
  [ "${lines[2]}" = "$(printf 'story/10.txt\t4')" ]
  [[ "$output" == *'plot-skeleton.sh story/rewrite/plot.md --body <text> --intent <text> --length "90字"'* ]]
  [[ "$output" == *"Write the plot body above the first heading"* ]]
  [[ "$output" != *synopsis* ]]
  [[ "$output" != *"Exists"* ]]
  [ -d story/rewrite/script ]
}

@test "story.sh takes the whole story in one file, and counts English in words" {
  printf 'One two three.' > novel.txt
  run sh "$STORY" novel.txt
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "$(printf 'novel.txt\t1')" ]
  [[ "$output" == *'rewrite/plot.md --body <text> --intent <text> --length "3 words"'* ]]
}

@test "story.sh asks before overwriting, and offers the missing scripts once the plot is done" {
  mkdir -p story/rewrite/script
  : > story/rewrite/script/1.md
  run sh "$STORY" story
  [ "${lines[1]}" = "Exists: story/rewrite/script/1.md" ]
  [[ "$output" == *"Overwrite the files"* ]]
  : > story/rewrite/plot.md
  printf 'story/1.txt\t1\t4\t港\n' > story/rewrite/.chapters.tsv
  run sh "$STORY" story
  [[ "$output" == *"only the missing scripts"* ]]
}

@test "story.sh fails on a missing path and a directory without stories" {
  run sh "$STORY" story/none.txt
  [ "$status" -eq 1 ]
  mkdir empty
  run sh "$STORY" empty
  [ "$status" -eq 1 ]
}

@test "chapters.sh prints the chapters without a script, numbered in order" {
  cp story/1.txt story/2.txt
  mkdir -p out/script
  printf 'story/1.txt\t1\t2\t港 の朝\nstory/1.txt\t3\t4\t返事\nstory/2.txt\t1\t4\t夜\n' > out/.chapters.tsv
  : > out/script/2.md
  run sh "$CHAPTERS" out
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "$(printf 'story/1.txt\t1\t2\t港 の朝\tout/script/1.md')" ]
  [ "${lines[1]}" = "$(printf 'story/2.txt\t1\t4\t夜\tout/script/3.md')" ]
  [[ "$output" == *"Reply with out/plot.md"* ]]
  : > out/script/1.md
  : > out/script/3.md
  run sh "$CHAPTERS" out
  [[ "$output" == "Reply with"* ]]
}

@test "chapters.sh refuses a list that leaves lines out" {
  mkdir -p out
  for list in '1\t3\tA' '2\t4\tA' '1\t5\tA' 'x\t4\tA'; do
    printf 'story/1.txt\t%b\n' "$list" > out/.chapters.tsv
    run sh "$CHAPTERS" out
    [ "$status" -eq 1 ]
  done
  rm out/.chapters.tsv
  run sh "$CHAPTERS" out
  [ "$status" -eq 1 ]
}

@test "check.sh prints each quote the script lacks, counting repeats" {
  printf 'A「行こうよ」\nB「うん」\n' > s.md
  run sh "$CHECK" s.md story/1.txt 1 4
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "2:「行こう」" ]
  [ "${lines[1]}" = "4:「港町」" ]
  [ "${lines[2]}" = "4:「うん」" ]
  [[ "${lines[3]}" == "If any quote above is spoken"* ]]
}

@test "check.sh prints nothing when the script holds every quote" {
  printf 'A「行こう」\nB「うん」\nB「うん」\n[「港町」を見る]\n' > s.md
  run sh "$CHECK" s.md story/1.txt 1 4
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "check.sh checks a quote that runs over lines" {
  printf '「ひとつ\nふたつ」\n' > story/3.txt
  printf 'A「ひと\nふたつ」\n' > s.md
  run sh "$CHECK" s.md story/3.txt 1 2
  [ "${lines[0]}" = "1:「ひとつ" ]
}

@test "check.sh fails without a script" {
  run sh "$CHECK" s.md story/1.txt 1 4
  [ "$status" -eq 1 ]
}

@test "check.sh puts the revising instruction on top once" {
  printf '## 港\nA「行こう」\n' > s.md
  sh "$CHECK" s.md story/1.txt 1 4
  sh "$CHECK" s.md story/1.txt 1 4
  [[ "$(head -n 1 s.md)" == "> Revise the part of the story"* ]]
  [ "$(grep -c '^> ' s.md)" -eq 1 ]
  [ "$(tail -n 2 s.md)" = "$(printf '## 港\nA「行こう」')" ]
}

@test "check.sh looks only at the chapter's lines" {
  printf 'A「行こう」\n' > s.md
  run sh "$CHECK" s.md story/1.txt 1 2
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}
