# Music create-skill conventions

Conventions the existing music skills establish — follow them when scaffolding a new one:

- **Measure audio in Python, run through uv:** put the analysis in `scripts/<name>.py` with its
  dependencies in PEP 723 inline metadata, and have `scripts/<name>.sh` check that `uv` is listed
  under `[tools]` in `mise.toml` before calling `uv run --quiet --script`. Read audio with
  `pedalboard.io.AudioFile`, which also opens the mp3 and m4a files references often come in.
  `mix-check` is a working example.
- **Print measurements as data, judgments as prompts:** the Python script prints tab-separated
  sections in dB; the shell script then prints `prompts/<step>.txt` with what to report and the
  rough thresholds to judge by, through `. "$(dirname -- "$0")/../../../../../shared/refs/prompt.sh"`
  and `prompt <step> key=value...`.
- **Advise in DAW-neutral terms:** say what to change by track or bus, processing kind,
  frequency and dB. Only a skill that drives the DAW itself names it, as `setup-mcp` does for
  Ableton Live.
- **Keep each skill self-contained** — never name another skill from the body.
