#!/usr/bin/env bats
# open.sh — the JSON on stdin, the gh pr create call, the body built from it, and the URL passed through.

bats_require_minimum_version 1.5.0

setup() {
  SCRIPT="$BATS_TEST_DIRNAME/open.sh"
  CALLS="$BATS_TEST_TMPDIR/calls"
  BODY="$BATS_TEST_TMPDIR/body"
  : > "$CALLS"
  cat > "$BATS_TEST_TMPDIR/gh" <<STUB
#!/usr/bin/env bash
echo "gh \$*" >> "$CALLS"
prev=""
for a in "\$@"; do
  [ "\$prev" = --body-file ] && cat "\$a" > "$BODY"
  prev="\$a"
done
echo "https://github.com/o/r/pull/1"
STUB
  chmod +x "$BATS_TEST_TMPDIR/gh"
  PATH="$BATS_TEST_TMPDIR:$PATH"
  FULL='{"title":"[chore] title","purpose":"Closes #7","approach":"- null guard","verification":"- open the list page","review_points":"- edge values"}'
}

@test "rejects a missing key, an extra key, a non-string value, an empty title or a stray argument" {
  run "$SCRIPT" <<<'{"title":"t","purpose":"p","approach":"a","verification":"v"}'
  [ "$status" -eq 2 ]
  run "$SCRIPT" <<<'{"title":"t","purpose":"p","approach":"a","verification":"v","review_points":"r","x":""}'
  [ "$status" -eq 2 ]
  run "$SCRIPT" <<<'{"title":"t","purpose":"p","approach":["a"],"verification":"v","review_points":"r"}'
  [ "$status" -eq 2 ]
  run "$SCRIPT" <<<'{"title":"","purpose":"p","approach":"a","verification":"v","review_points":"r"}'
  [ "$status" -eq 2 ]
  run "$SCRIPT" title <<<"$FULL"
  [ "$status" -eq 2 ]
  [ ! -s "$CALLS" ]
}

@test "creates the PR against main, assigned to @me, with the body file" {
  run --separate-stderr "$SCRIPT" <<<"$FULL"
  [ "$status" -eq 0 ]
  [ "$output" = "https://github.com/o/r/pull/1" ]
  [[ "$stderr" == *"Report the PR URL"* ]]
  grep -q 'gh pr create --base main --title \[chore\] title --assignee @me --body-file' "$CALLS"
}

@test "the body carries the four sections in order and not the title" {
  run "$SCRIPT" <<<"$FULL"
  [ "$(grep '^## ' "$BODY")" = "$(printf '## 目的\n## 実装方針\n## 確認方法\n## 見て欲しいポイント')" ]
  grep -q '^Closes #7$' "$BODY"
  grep -q '^- null guard$' "$BODY"
  grep -q '^- open the list page$' "$BODY"
  grep -q '^- edge values$' "$BODY"
  ! grep -q 'title' "$BODY" || false
}

@test "empty sections other than purpose are left out, and an empty purpose says so" {
  run "$SCRIPT" <<<'{"title":"t","purpose":"","approach":"","verification":"","review_points":""}'
  [ "$status" -eq 0 ]
  [ "$(cat "$BODY")" = "$(printf '## 目的\n\n(記載なし)')" ]
}

@test "--base, --draft and --label pass through to gh" {
  run "$SCRIPT" --base develop --draft --label App:x --label auto <<<"$FULL"
  [ "$status" -eq 0 ]
  grep -q -- '--base develop' "$CALLS"
  grep -q -- '--draft' "$CALLS"
  grep -q -- '--label App:x --label auto' "$CALLS"
}
