# Rules for writing any LLM-facing instruction (SKILL.md, AGENTS.md, prompts, command/workflow defs)

Hold only what the LLM must judge.

- Cut the obvious.
- Write the action to take, not the reason, the example, or what kind of step it is.
- Say what the input is, where it came from or where the output goes only where that changes what the LLM does.
- Describe forces rather than binding judgment to a fixed label.
- Cut each statement of what is not done: whatever is unwritten is not done. Keep a prohibition only where the wrong path is tempting and non-obvious.
- Grant judgment explicitly.
- Check the real files and configs; write the actual case.

- Order the body by the reader's workflow; order carries sequence. Add a heading or step number only where it scopes a rule set or is referenced by name elsewhere; otherwise a plain lead-in line is enough.
- Cut each sentence that puts another in different words. State what a thing does in one place; let the steps carry the rest.
- Merge lines that share a condition, an object, or an action into one.
- Lead each step with the command; only its arguments are left to decide.
- Write the frontmatter `description` as one sentence on what the skill does. Add a `Use when` sentence only for a situation that sentence does not already convey. Leave out example phrases, arguments, and how the skill works.

## SKILL.md only

- Keep each skill self-contained: never reference another skill from a skill body. Share overlapping behavior through the refs mechanism; cut "for X, use the Y skill" notes.
- Push deterministic work into `scripts/*.sh` the skill calls in one line.
- Merge consecutive deterministic scripts; split only across an LLM judgment.
- Write a command the skill runs as the command and its arguments alone, with no account of what the script does. The script prints whatever else the reader needs to act on its output — the judgment to make and the next command to run — its error message says what to do when it fails, and it prints nothing more.
- Keep the words a script prints for the reader in `prompts/<step>.txt` beside `scripts/`, one file per message, and print them with `prompt <step> key=value...` from `shared/refs/prompt.sh`, where `{key}` marks a value the script fills in. The script itself prints data lines and its error messages.
- Keep rule sets shared across skills in `.agents/refs/<name>-rules.md`. Load them with a `` Run `.agents/skills/<name>/refs.sh` `` line directly after the frontmatter, where `refs.sh` cats the refs file — not the Claude-only `` !`command` `` injection. In the body say "the loaded rules", never the refs path.
