#!/bin/sh
# List the latest compile errors/warnings from this repo's engine build log, scoped to the
# project's own source (newest compile only), then the steps to fix them. With an
# engine-control MCP bridge wired up, says to read them from its console instead; with
# Computer Use on the editor, says to recompile there.
[ -f .agents/refs/engine.sh ] || { echo "errors: .agents/refs/engine.sh not found — the kit isn't synced into this repo. Tell the user to run \`skill-kit game sync\`, then stop." >&2; exit 1; }
. .agents/refs/engine.sh
. "$(dirname -- "$0")/../../../../../shared/refs/prompt.sh"
mcp=$(control_mcp)
case $mcp in *computer*) gui=$mcp; mcp= ;; *) gui= ;; esac
if [ -n "$mcp" ]; then
  prompt read-mcp mcp="$mcp"
else
  errors=$(grep -oE "$(source_root)/[^(]*\([0-9]+,[0-9]+\): $(compile_error_pattern)" "$(build_log)" 2>/dev/null | tail -200 | sort -u)
  if [ -z "$errors" ]; then
    prompt clean
    exit 0
  fi
  echo "==> compile errors and warnings"
  printf '%s\n' "$errors"
fi
prompt next source_root="$(source_root)" third_party="$(third_party)"
if [ -n "$mcp" ]; then
  prompt recompile-mcp mcp="$mcp"
elif [ -n "$gui" ]; then
  prompt recompile-gui gui="$gui" hint="$(recompile_hint)" self="$0"
else
  prompt recompile-log hint="$(recompile_hint)"
fi
