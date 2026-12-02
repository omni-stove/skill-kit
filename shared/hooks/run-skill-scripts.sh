#!/usr/bin/env bash
# PreToolUse hook for Claude Code and Codex: deny reading a kit skill's script (a .sh under
# an entry of .agents/skills/, .agents/refs/ or .claude/skills/ that skill-kit sync linked), so the model runs it as the skill says
# instead of opening it first. A Read counts, and so does any tool call whose
# tool_input.command (a string, or an argv array, either maybe wrapped in sh -c) has a segment
# that starts with a file viewer naming such a script — whatever the shell tool is called. Anything else passes
# through with no output.
set -euo pipefail

input="$(cat)"
tool="$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null || true)"

base="$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null || true)"
base="${base:-$PWD}"

absolute() {
  case "$1" in
    /*) printf '%s' "$1" ;;
    *) printf '%s/%s' "$base" "$1" ;;
  esac
}

# A symlink alone does not tell: a repo may keep its own there, and sync lists only its links in .gitignore.
is_script() {
  local path entry
  path="$(absolute "$1")"
  [[ "$path" == *.sh ]] || return 1
  [[ "$path" =~ ^(.*/(\.agents/(skills|refs)|\.claude/skills))/([^/]+)(/.*)?$ ]] || return 1
  entry="${BASH_REMATCH[4]}"
  [ -L "${BASH_REMATCH[1]}/$entry" ] && grep -qxF -- "$entry" "${BASH_REMATCH[1]}/.gitignore" 2>/dev/null
}

script=
case "$tool" in
  Read)
    path="$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null || true)"
    is_script "$path" && script="$path"
    ;;
  *)
    cmd="$(printf '%s' "$input" | jq -r '.tool_input.command // empty
      | if type == "array" then (if (.[0] // "" | test("(^|/)(ba|z)?sh$")) and (.[1] // "" | test("^-l?c$")) then .[2] // "" else join(" ") end)
        else tostring end' 2>/dev/null || true)"
    # A string that wraps the command in sh -c, as Codex sends it.
    cmd="$(printf '%s' "$cmd" | sed -E "s/^[[:space:]]*([^[:space:]]*\/)?(ba|z)?sh -l?c [\"']?//")"
    # Every segment counts, so `cd repo && cat script` is caught; a segment ends at a redirect.
    while IFS= read -r seg; do
      seg="${seg%%[<>]*}"
      read -r -a words <<<"$seg" || true
      case "${words[0]:-}" in
        cd)
          w="${words[1]:-}"
          w="${w#[\"\']}"
          w="${w%[\"\']}"
          [ -z "$w" ] || base="$(absolute "$w")"
          ;;
        cat | head | tail | sed | less | more | bat | nl | awk | view | grep | rg)
          for w in "${words[@]:1}"; do
            w="${w#[\"\']}"
            w="${w%[\"\']}"
            if is_script "$w"; then script="$w"; break 2; fi
          done
          ;;
      esac
    done < <(printf '%s\n' "$cmd" | tr ';&|()`' '\n')
    ;;
esac
[ -n "$script" ] || exit 0

jq -n '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "deny",
    permissionDecisionReason: "Just run the script."
  }
}'
