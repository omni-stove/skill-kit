#!/usr/bin/env bats
# skill-kit CLI — domain-first deploy: symlink shared + one domain's entries, record
# the domain, keep real-file overrides, prune dead links, gitignore what the kit owns.

setup() {
  CLI="$BATS_TEST_DIRNAME/skill-kit"
  REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"

  # Fixture mini-kit deployed via SKILL_KIT_HOME: shared + five domains.
  kit="$BATS_TEST_TMPDIR/kit"
  mkdir -p "$kit/bin" "$kit/shared/skills/common" "$kit/shared/refs" "$kit/shared/hooks"
  mkdir -p "$kit/domains/game/skills/gfoo" "$kit/domains/game/refs"
  mkdir -p "$kit/domains/story/skills/sfoo" "$kit/domains/story/refs"
  mkdir -p "$kit/domains/code/skills/cfoo" "$kit/domains/code/refs"
  mkdir -p "$kit/domains/music/skills/mfoo"
  mkdir -p "$kit/domains/3d"
  # bin marker so self-detect logic in the real CLI stays satisfiable if ever exercised.
  cp "$CLI" "$kit/bin/skill-kit"
  echo common > "$kit/shared/skills/common/SKILL.md"
  echo sharedref > "$kit/shared/refs/s.md"
  echo hook > "$kit/shared/hooks/h.sh"
  echo gskill > "$kit/domains/game/skills/gfoo/SKILL.md"
  echo gameref > "$kit/domains/game/refs/g.md"
  echo sskill > "$kit/domains/story/skills/sfoo/SKILL.md"
  echo storyref > "$kit/domains/story/refs/st.md"
  echo cskill > "$kit/domains/code/skills/cfoo/SKILL.md"
  echo coderef > "$kit/domains/code/refs/c.md"
  echo mskill > "$kit/domains/music/skills/mfoo/SKILL.md"

  target="$BATS_TEST_TMPDIR/target"
  mkdir -p "$target"
  cd "$target" || exit
}

# Turn the fixture kit into a git clone tracking a bare origin, so `update`'s
# `git pull --ff-only` has a real upstream to talk to.
make_git_kit() {
  origin="$BATS_TEST_TMPDIR/origin.git"
  git init -q --bare "$origin"
  git -C "$kit" init -q -b main
  git -C "$kit" add -A
  git -C "$kit" -c user.email=t@t -c user.name=t commit -qm init
  git -C "$kit" remote add origin "$origin"
  git -C "$kit" push -qu origin main
}

@test "no args prints usage and fails" {
  run "$CLI"
  [ "$status" -eq 1 ]
  [[ "$output" == *"usage: skill-kit"* ]]
}

@test "unknown domain fails" {
  SKILL_KIT_HOME="$kit" run "$CLI" film sync
  [ "$status" -eq 1 ]
}

@test "sync fails when the kit home does not exist" {
  SKILL_KIT_HOME="$BATS_TEST_TMPDIR/nowhere" run "$CLI" game sync
  [ "$status" -eq 1 ]
  [[ "$output" == *"not found"* ]]
}

@test "game sync deploys shared + game, not story" {
  SKILL_KIT_HOME="$kit" run "$CLI" game sync
  [ "$status" -eq 0 ]
  [ -L .agents/skills/common ]   # shared
  [ -L .agents/skills/gfoo ]     # game
  [ ! -e .agents/skills/sfoo ]   # story absent
  [ ! -e .agents/skills/cfoo ]   # code absent
  [ -L .claude/skills/gfoo ]
  [ -L .agents/hooks/h.sh ] && [ -L .claude/hooks/h.sh ]
  [ -L .agents/refs/s.md ] && [ -L .agents/refs/g.md ]
  [ ! -e .agents/refs/st.md ]
  [ ! -e .claude/refs ]          # refs to .agents only
}

@test "code sync deploys shared + code, not game or story" {
  SKILL_KIT_HOME="$kit" run "$CLI" code sync
  [ "$status" -eq 0 ]
  [ -L .agents/skills/common ] && [ -L .agents/skills/cfoo ]
  [ ! -e .agents/skills/gfoo ] && [ ! -e .agents/skills/sfoo ]
  [ -L .agents/refs/c.md ] && [ ! -e .agents/refs/g.md ]
  [ "$(cat .agents/refs/domain)" = "code" ]
}

@test "music sync deploys shared + music, not the other domains" {
  SKILL_KIT_HOME="$kit" run "$CLI" music sync
  [ "$status" -eq 0 ]
  [ -L .agents/skills/common ] && [ -L .agents/skills/mfoo ]
  [ ! -e .agents/skills/cfoo ] && [ ! -e .agents/skills/gfoo ] && [ ! -e .agents/skills/sfoo ]
  [ "$(cat .agents/refs/domain)" = "music" ]
}

@test "3d sync deploys shared alone while the domain has no skills of its own" {
  SKILL_KIT_HOME="$kit" run "$CLI" 3d sync
  [ "$status" -eq 0 ]
  [ -L .agents/skills/common ]
  [ ! -e .agents/skills/gfoo ] && [ ! -e .agents/skills/mfoo ]
  [ "$(cat .agents/refs/domain)" = "3d" ]
}

@test "sync records the domain marker as a real, tracked file" {
  SKILL_KIT_HOME="$kit" run "$CLI" story sync
  [ "$status" -eq 0 ]
  [ -f .agents/refs/domain ] && [ ! -L .agents/refs/domain ]
  [ "$(cat .agents/refs/domain)" = "story" ]
  ! grep -Fxq "domain" .agents/refs/.gitignore || false
}

@test "sync seeds AGENTS.md and a CLAUDE.md that only imports it" {
  SKILL_KIT_HOME="$kit" run "$CLI" game sync
  [ "$status" -eq 0 ]
  [ -f AGENTS.md ] && [ ! -L AGENTS.md ]
  [ -f CLAUDE.md ] && [ ! -L CLAUDE.md ]
  [ "$(cat CLAUDE.md)" = "@AGENTS.md" ]
}

@test "existing AGENTS.md / CLAUDE.md are never overwritten" {
  echo myagents > AGENTS.md
  echo myclaude > CLAUDE.md
  SKILL_KIT_HOME="$kit" run "$CLI" game sync
  [ "$status" -eq 0 ]
  [ "$(cat AGENTS.md)" = "myagents" ]
  [ "$(cat CLAUDE.md)" = "myclaude" ]
}

@test "no-domain sync reuses the recorded domain" {
  SKILL_KIT_HOME="$kit" "$CLI" game sync
  SKILL_KIT_HOME="$kit" run "$CLI" sync
  [ "$status" -eq 0 ]
  [[ "$output" == *"[game]"* ]]
  [ -L .agents/skills/gfoo ]
}

@test "no-domain sync with no marker fails" {
  SKILL_KIT_HOME="$kit" run "$CLI" sync
  [ "$status" -eq 1 ]
  [[ "$output" == *"no domain recorded"* ]]
}

@test "a real local file is an override: left untouched and not gitignored" {
  mkdir -p .agents/refs
  echo mine > .agents/refs/g.md
  SKILL_KIT_HOME="$kit" run "$CLI" game sync
  [ "$status" -eq 0 ]
  [ ! -L .agents/refs/g.md ]
  [ "$(cat .agents/refs/g.md)" = "mine" ]
  ! grep -Fxq "g.md" .agents/refs/.gitignore || false
}

@test "re-sync prunes links whose kit entry was removed upstream" {
  SKILL_KIT_HOME="$kit" "$CLI" game sync
  rm -r "$kit/domains/game/skills/gfoo"
  SKILL_KIT_HOME="$kit" run "$CLI" game sync
  [ "$status" -eq 0 ]
  [ ! -e .agents/skills/gfoo ] && [ ! -L .agents/skills/gfoo ]
  [ -L .agents/skills/common ]   # shared survives
}

@test "re-sync keeps the repo's own symlink that the kit never listed" {
  SKILL_KIT_HOME="$kit" "$CLI" game sync
  mkdir -p .agents/skills/env
  ln -s ../../.agents/skills/env .claude/skills/env
  SKILL_KIT_HOME="$kit" run "$CLI" game sync
  [ "$status" -eq 0 ]
  [ -L .claude/skills/env ]
  ! grep -Fxq "env" .claude/skills/.gitignore || false
}

@test "a stale whole-dir symlink from an older layout is replaced" {
  mkdir -p old-kit-skills .agents
  ln -s "$PWD/old-kit-skills" .agents/skills
  SKILL_KIT_HOME="$kit" run "$CLI" game sync
  [ "$status" -eq 0 ]
  [ ! -L .agents/skills ] && [ -d .agents/skills ]
  [ -L .agents/skills/gfoo ]
}

add_real_hooks() {
  cp "$REPO_ROOT"/shared/hooks/llm-instruction-rules.sh "$REPO_ROOT"/shared/hooks/run-skill-scripts.sh "$kit/shared/hooks/"
}

@test "the first sync registers the hooks for Claude Code and Codex" {
  add_real_hooks
  SKILL_KIT_HOME="$kit" run "$CLI" game sync
  [ "$status" -eq 0 ]
  [ "$(jq -r '.hooks.PreToolUse | map(.matcher) | join(" ")' .claude/settings.json)" = "Write|Edit Read|Bash" ]
  [ "$(jq -r '.hooks.PreToolUse[0].hooks[0].command' .claude/settings.json)" = '"$CLAUDE_PROJECT_DIR/.claude/hooks/llm-instruction-rules.sh"' ]
  [ "$(jq -r '.hooks.PreToolUse[1].hooks[0].command' .claude/settings.json)" = '"$CLAUDE_PROJECT_DIR/.claude/hooks/run-skill-scripts.sh"' ]
  [ "$(jq -r '.hooks.PreToolUse[0].matcher' .codex/hooks.json)" = "null" ]
  [ "$(jq -r '.hooks.PreToolUse[0].hooks[0].command' .codex/hooks.json)" = "sh -c 'exec \"\$(git rev-parse --show-toplevel)/.agents/hooks/run-skill-scripts.sh\"'" ]
}

@test "the first sync copies llm-instruction-rules.sh as a tracked file, linking it nowhere" {
  add_real_hooks
  SKILL_KIT_HOME="$kit" "$CLI" game sync
  hook=.claude/hooks/llm-instruction-rules.sh
  [ -f "$hook" ] && [ ! -L "$hook" ] && [ -x "$hook" ]
  cmp "$hook" "$kit/shared/hooks/llm-instruction-rules.sh"
  ! grep -qF llm-instruction-rules .claude/hooks/.gitignore || false
  [ ! -L .agents/hooks/llm-instruction-rules.sh ]
  [ -L .claude/hooks/run-skill-scripts.sh ]
}

@test "later syncs leave the copied hook as the repo edited it" {
  add_real_hooks
  SKILL_KIT_HOME="$kit" "$CLI" game sync
  echo mine > .claude/hooks/llm-instruction-rules.sh
  SKILL_KIT_HOME="$kit" "$CLI" sync
  [ "$(cat .claude/hooks/llm-instruction-rules.sh)" = mine ]
}

@test "later syncs do not bring back a copied hook the repo unregistered and deleted" {
  add_real_hooks
  SKILL_KIT_HOME="$kit" "$CLI" game sync
  echo '{"hooks":{}}' > .claude/settings.json
  rm .claude/hooks/llm-instruction-rules.sh
  SKILL_KIT_HOME="$kit" "$CLI" sync
  [ ! -e .claude/hooks/llm-instruction-rules.sh ]
}

@test "a repo synced while the hook was a link gets the copy in its place" {
  add_real_hooks
  SKILL_KIT_HOME="$kit" "$CLI" game sync
  for dir in .claude .agents; do
    ln -sfn "$kit/shared/hooks/llm-instruction-rules.sh" "$dir/hooks/llm-instruction-rules.sh"
    echo llm-instruction-rules.sh >> "$dir/hooks/.gitignore"
  done
  SKILL_KIT_HOME="$kit" "$CLI" sync
  [ -f .claude/hooks/llm-instruction-rules.sh ] && [ ! -L .claude/hooks/llm-instruction-rules.sh ]
  [ ! -L .agents/hooks/llm-instruction-rules.sh ]
  ! grep -qF llm-instruction-rules .claude/hooks/.gitignore || false
}

@test "later syncs and updates leave the hook settings alone, edited or deleted" {
  add_real_hooks
  make_git_kit
  SKILL_KIT_HOME="$kit" "$CLI" game sync
  echo '{"hooks":{}}' > .claude/settings.json
  rm .codex/hooks.json
  SKILL_KIT_HOME="$kit" "$CLI" sync
  SKILL_KIT_HOME="$kit" "$CLI" update
  [ "$(cat .claude/settings.json)" = '{"hooks":{}}' ]
  [ ! -e .codex/hooks.json ]
}

@test "the first sync adds the hooks to existing settings without touching the rest" {
  add_real_hooks
  mkdir -p .claude .codex
  echo '{"permissions":{"allow":["Bash(ls)"]},"hooks":{"PreToolUse":[{"matcher":"Read","hooks":[]}]}}' > .claude/settings.json
  echo '{"hooks":{"Stop":[{"hooks":[]}]}}' > .codex/hooks.json
  SKILL_KIT_HOME="$kit" "$CLI" game sync
  [ "$(jq -r '.permissions.allow[0]' .claude/settings.json)" = "Bash(ls)" ]
  [ "$(jq -r '.hooks.PreToolUse | map(.matcher) | join(" ")' .claude/settings.json)" = "Read Write|Edit Read|Bash" ]
  [ "$(jq -r '.hooks.Stop | length' .codex/hooks.json)" -eq 1 ]
  [ "$(jq -r '.hooks.PreToolUse | length' .codex/hooks.json)" -eq 1 ]
}

@test "the first sync prints the entry when the settings cannot be edited" {
  add_real_hooks
  mkdir -p .claude
  echo 'not json' > .claude/settings.json
  SKILL_KIT_HOME="$kit" run "$CLI" game sync
  [ "$status" -eq 0 ]
  [[ "$output" == *'"matcher": "Write|Edit"'* ]]
  [ "$(cat .claude/settings.json)" = "not json" ]
  [ -e .agents/refs/domain ]
}

@test "the Codex hook command runs the hook from a subdirectory" {
  printf '#!/bin/sh\necho ran\n' > "$kit/shared/hooks/run-skill-scripts.sh"
  chmod +x "$kit/shared/hooks/run-skill-scripts.sh"
  git init -q
  SKILL_KIT_HOME="$kit" "$CLI" game sync
  mkdir sub
  cmd=$(jq -r '.hooks.PreToolUse[0].hooks[0].command' .codex/hooks.json)
  run sh -c "cd sub && $cmd"
  [ "$output" = "ran" ]
}

@test "update with nothing new upstream says so instead of claiming an update" {
  make_git_kit
  SKILL_KIT_HOME="$kit" run "$CLI" game update
  [ "$status" -eq 0 ]
  [[ "$output" == *"already up to date"* ]]
  [[ "$output" != *"skill-kit: updated"* ]]
  [ -L .agents/skills/gfoo ]   # still re-syncs
}

@test "update with new upstream commits reports updated" {
  make_git_kit
  work="$BATS_TEST_TMPDIR/work"
  git clone -q "$origin" "$work"
  echo new > "$work/newfile"
  git -C "$work" add newfile
  git -C "$work" -c user.email=t@t -c user.name=t commit -qm change
  git -C "$work" push -q
  SKILL_KIT_HOME="$kit" run "$CLI" game update
  [ "$status" -eq 0 ]
  [[ "$output" == *"skill-kit: updated"* ]]
  [[ "$output" != *"already up to date"* ]]
}

@test "sync links the domain's experimental skills, the domain's own skill winning a name clash" {
  mkdir -p "$kit/domains/story/experimental/skills/sexp" "$kit/domains/story/experimental/skills/sfoo"
  echo exp > "$kit/domains/story/experimental/skills/sexp/SKILL.md"
  SKILL_KIT_HOME="$kit" "$CLI" story sync
  [ "$(readlink .agents/skills/sexp)" = "$kit/domains/story/experimental/skills/sexp" ]
  [ "$(readlink .claude/skills/sexp)" = "$kit/domains/story/experimental/skills/sexp" ]
  [ "$(readlink .agents/skills/sfoo)" = "$kit/domains/story/skills/sfoo" ]
  grep -qx sexp .agents/skills/.gitignore
}

@test "self-detects the kit repo when run from its own checkout" {
  env -u SKILL_KIT_HOME "$REPO_ROOT/bin/skill-kit" story sync
  [ -L .agents/skills/write ]
  [ "$(readlink .agents/skills/write)" = "$REPO_ROOT/domains/story/skills/write" ]
  [ -L .agents/skills/character ]
  [ "$(readlink .agents/skills/character)" = "$REPO_ROOT/shared/skills/character" ]
  [ "$(readlink .agents/skills/cap)" = "$REPO_ROOT/shared/skills/cap" ]
}
