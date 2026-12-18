#!/usr/bin/env bats
# branch.sh — a free name is cut from origin/<base> with the uncommitted changes; a name taken
# locally or only on origin is refused and leaves the current branch as it is.

bats_require_minimum_version 1.5.0

setup() {
  SCRIPT="$BATS_TEST_DIRNAME/branch.sh"
  export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
  git init -q --bare "$BATS_TEST_TMPDIR/origin.git"
  git init -q -b main "$BATS_TEST_TMPDIR/repo"
  cd "$BATS_TEST_TMPDIR/repo" || exit
  git remote add origin "$BATS_TEST_TMPDIR/origin.git"
  echo one > file
  git add file
  git commit -qm init
  git push -q origin main main:develop
  git fetch -q origin
}

@test "creates the branch from the base and carries uncommitted changes" {
  echo two > file
  run --separate-stderr "$SCRIPT" feature
  [ "$status" -eq 0 ]
  [ "$(git rev-parse --abbrev-ref HEAD)" = feature ]
  [ "$(cat file)" = two ]
  [[ "$stderr" == *"push.sh"* ]]
}

@test "cuts from the base given" {
  git commit -q --allow-empty -m ahead
  git push -q origin main
  run "$SCRIPT" feature develop
  [ "$status" -eq 0 ]
  [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/develop)" ]
}

@test "refuses a name taken locally" {
  git branch feature
  run --separate-stderr "$SCRIPT" feature
  [ "$status" -eq 1 ]
  [[ "$stderr" == *"feature already exists locally"* ]]
  [ "$(git rev-parse --abbrev-ref HEAD)" = main ]
}

@test "refuses a name that is only on origin, with no tracking ref here" {
  git push -q origin main:feature
  git update-ref -d refs/remotes/origin/feature
  run --separate-stderr "$SCRIPT" feature
  [ "$status" -eq 1 ]
  [[ "$stderr" == *"feature already exists on origin"* ]]
  [ "$(git rev-parse --abbrev-ref HEAD)" = main ]
  ! git show-ref --verify --quiet refs/heads/feature || false
}

@test "a name that only ends the same on origin is free" {
  git push -q origin main:fix/feature
  run "$SCRIPT" feature
  [ "$status" -eq 0 ]
}

@test "creates nothing when origin cannot be asked" {
  git remote set-url origin "$BATS_TEST_TMPDIR/missing.git"
  run "$SCRIPT" feature
  [ "$status" -ne 0 ]
  [ "$(git rev-parse --abbrev-ref HEAD)" = main ]
}

@test "rejects no argument or more than two" {
  run "$SCRIPT"
  [ "$status" -eq 2 ]
  run "$SCRIPT" a b c
  [ "$status" -eq 2 ]
}
