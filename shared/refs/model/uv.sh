#!/bin/sh
# Sourced by the scripts that run Python through uv. need_uv exits 1 unless the repo lists uv.
need_uv() {
  if ! grep -qE '^"?uv"? *=' mise.toml 2>/dev/null || ! command -v uv >/dev/null; then
    echo "uv is not listed under [tools] in mise.toml; add uv = \"<major of \`mise latest uv\`>\" there, run \`mise install\`, then run this again" >&2
    exit 1
  fi
}
