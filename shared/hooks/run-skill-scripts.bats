#!/usr/bin/env bats
# run-skill-scripts.sh — PreToolUse hook on Read|Bash: reading a kit skill's script is denied
# with the step to run it; anything else passes through silently.

setup() {
  HOOK="$BATS_TEST_DIRNAME/run-skill-scripts.sh"
  REPO="$BATS_TEST_TMPDIR/repo"
  kit="$BATS_TEST_TMPDIR/kit"
  mkdir -p "$kit/write" "$kit/pr" "$REPO/.agents/skills" "$REPO/.agents/refs" "$REPO/.claude/skills"
  : >"$kit/others.sh"
  for dir in .agents .claude; do
    ln -s "$kit/write" "$REPO/$dir/skills/write"
    ln -s "$kit/pr" "$REPO/$dir/skills/pr"
    printf '%s\n' .gitignore write pr >"$REPO/$dir/skills/.gitignore"
  done
  ln -s "$kit/others.sh" "$REPO/.agents/refs/others.sh"
  printf '%s\n' .gitignore others.sh >"$REPO/.agents/refs/.gitignore"
  cd "$REPO" || return
}

read_file() {
  jq -n --arg p "$1" '{tool_name: "Read", tool_input: {file_path: $p}}' | bash "$HOOK"
}

bash_cmd() {
  jq -n --arg c "$1" '{tool_name: "Bash", tool_input: {command: $c}}' | bash "$HOOK"
}

denied() {
  [ "$status" -eq 0 ]
  [ "$(printf '%s' "$output" | jq -r .hookSpecificOutput.permissionDecision)" = "deny" ]
  [ "$(printf '%s' "$output" | jq -r .hookSpecificOutput.permissionDecisionReason)" = "Just run the script." ]
}

passed() {
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "reading a skill's script, refs.sh or a shared ref script is denied" {
  run read_file "$REPO"/.agents/skills/write/scripts/source.sh
  denied
  run read_file "$REPO"/.agents/skills/write/refs.sh
  denied
  run read_file "$REPO"/.agents/refs/others.sh
  denied
  run read_file "$REPO"/.claude/skills/write/scripts/source.sh
  denied
}

@test "a script the repo defined itself passes" {
  mkdir -p .agents/skills/own/scripts
  ln -s ../../.agents/skills/own .claude/skills/own
  : >.agents/refs/own.sh
  # A real directory overriding a kit name, with the name still listed.
  rm .agents/skills/pr
  mkdir -p .agents/skills/pr/scripts
  run read_file "$REPO"/.agents/skills/own/scripts/a.sh
  passed
  run read_file "$REPO"/.claude/skills/own/scripts/a.sh
  passed
  run read_file "$REPO"/.agents/skills/pr/scripts/open.sh
  passed
  run bash_cmd "cat .agents/refs/own.sh .agents/skills/own/scripts/a.sh"
  passed
  run bash_cmd "cat .agents/refs/own.sh .agents/refs/others.sh"
  denied
}

@test "a relative path resolves from the input's cwd, then from a cd in the command" {
  cd / || return
  run bash -c "jq -n --arg d '$REPO' '{cwd: \$d, tool_name: \"Bash\", tool_input: {command: \"cat .agents/refs/others.sh\"}}' | bash '$HOOK'"
  denied
  run bash_cmd "cd $REPO && cat .agents/refs/others.sh"
  denied
  run bash_cmd "cd '$REPO/.agents' && cd .. && cat .agents/refs/others.sh"
  denied
}

@test "reading other files passes" {
  run read_file "$REPO"/.agents/skills/write/SKILL.md
  passed
  run read_file "$REPO"/.agents/hooks/before-skill.sh
  passed
  run read_file "$REPO"/domains/story/skills/write/scripts/source.sh
  passed
}

@test "a viewer command on a script is denied" {
  run bash_cmd "cat .agents/skills/write/scripts/source.sh"
  denied
  run bash_cmd "sed -n '1,40p' '.agents/refs/others.sh' | head"
  denied
  run bash_cmd "cd $REPO && cat .agents/skills/write/scripts/others.sh; ls"
  denied
  run bash_cmd "ls .agents/skills/pr; sed -n 40,80p .agents/skills/pr/scripts/open.sh"
  denied
  run bash_cmd "grep -n body .agents/skills/pr/scripts/open.sh"
  denied
}

@test "running a script passes, with stdin from a viewer too" {
  run bash_cmd ".agents/skills/write/scripts/source.sh plot/01.md"
  passed
  run bash_cmd "cat report.md | .agents/skills/staging/scripts/save.sh a.txt"
  passed
  run bash_cmd "cat"
  passed
  run bash_cmd "cd $REPO && .agents/skills/write/scripts/source.sh plot/01.md 2>&1 | tail -30"
  passed
  run bash_cmd "cat > .agents/skills/x/scripts/label.sh <<'EOF'"
  passed
}

@test "a shell tool under another name, or with an argv array, is checked too" {
  run bash -c "jq -n '{tool_name: \"shell\", tool_input: {command: \"cat .agents/refs/others.sh\"}}' | bash '$HOOK'"
  denied
  run bash -c "jq -n '{tool_name: \"shell\", tool_input: {command: [\"sed\", \"-n\", \"1,9p\", \".agents/refs/others.sh\"]}}' | bash '$HOOK'"
  denied
  run bash -c "jq -n '{tool_name: \"shell\", tool_input: {command: [\"bash\", \"-lc\", \"cat .agents/refs/others.sh\"]}}' | bash '$HOOK'"
  denied
  run bash_cmd "/bin/zsh -lc 'head .agents/refs/others.sh'"
  denied
  run bash -c "jq -n '{tool_name: \"shell\", tool_input: {command: [\"bash\", \"-lc\", \".agents/refs/others.sh a.txt\"]}}' | bash '$HOOK'"
  passed
}

@test "other tools and malformed input pass" {
  run bash -c "jq -n '{tool_name: \"Edit\", tool_input: {file_path: \"/r/.agents/refs/x.sh\"}}' | bash '$HOOK'"
  passed
  run bash -c "echo 'not json' | bash '$HOOK'"
  passed
}
