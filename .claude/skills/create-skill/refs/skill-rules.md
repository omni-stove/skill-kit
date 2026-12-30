# Rules for writing a skill in this kit

- Write the frontmatter `description` as one sentence on what the skill does. Add a `Use when` sentence only for a situation that sentence does not already convey. Leave out example phrases, arguments, and how the skill works.
- Keep the body free of references to other skills; share overlapping behavior through the refs mechanism.
- Push deterministic work into `scripts/*.sh`, each called in one line; split a script only across an LLM judgment.
- Write a command as the command and its arguments alone. Its script prints only what the reader needs to act on its output, such as the judgment to make and the next command to run, and its error message says what to do when it fails.
- Keep the words a script prints for the reader, error messages aside, in `prompts/<step>.txt` beside `scripts/`, one file per message, and print them with `prompt <step> key=value...` from `shared/refs/prompt.sh`, where `{key}` marks a value the script fills in.
- Keep rule sets shared across skills in `.agents/refs/<name>-rules.md`. Load them with a `` Run `.agents/skills/<name>/refs.sh` `` line directly after the frontmatter, where `refs.sh` cats the refs file — not the Claude-only `` !`command` `` injection. In the body say "the loaded rules", never the refs path.
