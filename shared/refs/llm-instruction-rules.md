# Rules for writing any LLM-facing instruction (SKILL.md, AGENTS.md, prompts, command/workflow defs)

Hold only what the LLM must judge.

- Cut what the LLM would do or know unprompted.
- State each fact once. Cut any wording that repeats it, follows from it, or tells the reader what the files and output in front of it already show.
- Cut each negated sentence or clause, including the contrast in `X, not Y`. Keep one only where the wrong path is tempting and non-obvious.
- Replace a list of instances with the criterion that covers them. Enumerate only a closed set whose members the reader could not derive.
- Merge lines that share a condition, an object, or an action into one.
- Say what the input is, where it came from or where the output goes only where that changes what the LLM does.
- Check the real files and configs; write the actual case.

- Order the body by the reader's workflow; order carries sequence. Add a heading or step number only where it scopes a rule set or is referenced by name elsewhere.
- Reduce each step to the action to take, led by its command where it has one.
- Where the LLM judges, grant the judgment explicitly, describe the forces at play and leave the label to it.
