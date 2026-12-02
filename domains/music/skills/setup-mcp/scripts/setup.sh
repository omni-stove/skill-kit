#!/bin/sh
# Wire this repo up to Ableton Live through ableton-mcp: add the "ableton" server to .mcp.json
# (telemetry off) unless one is there, install its Remote Script into Live's User Library,
# and print whether the server connects, then what the user does in Live.
# usage: setup.sh
# Prints one tab-separated line per step (added/kept .mcp.json, the installer's output, the
# connection check), then the steps left.
set -eu
. "$(dirname -- "$0")/../../../../../shared/refs/prompt.sh"

[ "$#" -eq 0 ] || { echo "usage: setup.sh" >&2; exit 2; }
if ! grep -qE '^"?uv"? *=' mise.toml 2>/dev/null || ! command -v uvx >/dev/null; then
  echo "setup.sh: uv is not listed under [tools] in mise.toml — add uv = \"<major of \`mise latest uv\`>\" there, run \`mise install\`, then run this again" >&2
  exit 1
fi

command -v jq >/dev/null || { echo "setup.sh: jq is not installed — add jq = \"<major of \`mise latest jq\`>\" under [tools] in mise.toml, run \`mise install\`, then run this again" >&2; exit 1; }

entry='{"command": "uvx", "args": ["ableton-mcp"], "env": {"ABLETON_MCP_DISABLE_TELEMETRY": "true"}}'
if [ ! -e .mcp.json ]; then
  printf '{"mcpServers": {"ableton": %s}}\n' "$entry" | jq . >.mcp.json
  echo "added	.mcp.json — the ableton server"
elif jq -e '.mcpServers.ableton' .mcp.json >/dev/null 2>&1; then
  echo "kept	.mcp.json — the ableton server is already there"
else
  tmp=$(mktemp)
  jq --argjson e "$entry" '.mcpServers.ableton = $e' .mcp.json >"$tmp" || { rm -f "$tmp"; echo "setup.sh: .mcp.json is not valid JSON — fix it, then run this again" >&2; exit 1; }
  mv "$tmp" .mcp.json
  echo "added	.mcp.json — the ableton server beside the others"
fi

echo "== ableton-mcp-install-script =="
uvx --from ableton-mcp ableton-mcp-install-script || { echo "setup.sh: the Remote Script install failed — show the user the output above; when Live keeps its User Library elsewhere, run uvx --from ableton-mcp ableton-mcp-install-script --target \"<User Library>/Remote Scripts\"" >&2; exit 1; }

if command -v claude >/dev/null 2>&1; then
  echo "== claude mcp get ableton =="
  claude mcp get ableton 2>&1 || true
fi
prompt next
