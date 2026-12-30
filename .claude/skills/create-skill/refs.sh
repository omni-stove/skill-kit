#!/bin/sh
# Print the create-skill conventions for one domain, the rules for writing a skill,
# then the rules for writing any LLM-facing instruction. $1 = game|story|code|music|3d.
cat ".claude/skills/create-skill/refs/${1:?usage: refs.sh game|story|code|music|3d}.md"
echo
cat .claude/skills/create-skill/refs/skill-rules.md
echo
cat shared/refs/llm-instruction-rules.md
