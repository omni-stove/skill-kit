#!/usr/bin/env bats
# setup.sh — the ableton server added to .mcp.json once, beside any others, with uvx stubbed.

bats_require_minimum_version 1.5.0

setup() {
  SCRIPT="$BATS_TEST_DIRNAME/setup.sh"
  cd "$BATS_TEST_TMPDIR" || exit
  export MISE_TRUSTED_CONFIG_PATHS="$BATS_TEST_TMPDIR"
  printf '[tools]\nuv = "0"\n' > mise.toml
  mkdir bin
  printf '#!/bin/sh\necho "installed AbletonMCP"\n' > bin/uvx
  printf '#!/bin/sh\nexit 0\n' > bin/claude
  chmod +x bin/uvx bin/claude
  PATH="$BATS_TEST_TMPDIR/bin:$PATH"
}

@test "creates .mcp.json with the ableton server, telemetry off" {
  run --separate-stderr "$SCRIPT"
  [ "$status" -eq 0 ]
  [[ "$output" == *"added	.mcp.json — the ableton server"* ]]
  [[ "$output" == *"installed AbletonMCP"* ]]
  [ "$(jq -r '.mcpServers.ableton.args[0]' .mcp.json)" = "ableton-mcp" ]
  [ "$(jq -r '.mcpServers.ableton.env.ABLETON_MCP_DISABLE_TELEMETRY' .mcp.json)" = "true" ]
}

@test "adds the server beside the existing ones, and keeps it on a second run" {
  echo '{"mcpServers": {"other": {"command": "x"}}}' > .mcp.json
  run --separate-stderr "$SCRIPT"
  [[ "$output" == *"beside the others"* ]]
  [ "$(jq -r '.mcpServers.other.command' .mcp.json)" = "x" ]
  run --separate-stderr "$SCRIPT"
  [[ "$output" == *"kept	.mcp.json"* ]]
}

@test "stops when uv is not in mise.toml" {
  printf '[tools]\n' > mise.toml
  run --separate-stderr "$SCRIPT"
  [ "$status" -eq 1 ]
  [[ "$stderr" == *"uv is not listed under [tools]"* ]]
  [ ! -e .mcp.json ]
}

@test "stops when the Remote Script install fails" {
  printf '#!/bin/sh\nexit 1\n' > bin/uvx
  run --separate-stderr "$SCRIPT"
  [ "$status" -eq 1 ]
  [[ "$stderr" == *"Remote Script install failed"* ]]
}
