#!/usr/bin/env bats
# check.sh — argument and tool checks that run before any audio is read.

bats_require_minimum_version 1.5.0

setup() {
  SCRIPT="$BATS_TEST_DIRNAME/check.sh"
  cd "$BATS_TEST_TMPDIR" || exit
}

@test "no arguments prints the usage" {
  run --separate-stderr "$SCRIPT"
  [ "$status" -eq 2 ]
  [[ "$stderr" == usage:* ]]
}

@test "uv missing from mise.toml says to add it" {
  printf '[tools]\n' > mise.toml
  run --separate-stderr "$SCRIPT" mix.wav
  [ "$status" -eq 1 ]
  [[ "$stderr" == *"uv is not listed under [tools] in mise.toml"* ]]
}
