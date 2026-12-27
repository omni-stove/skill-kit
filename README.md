# skill-kit

Skills for coding agents. Each repo takes one domain, and every domain also gets the shared
skills in `shared/skills/`.

- **[game](domains/game/README.md)** — game development, on any engine (Unity, Godot, Unreal, custom).
- **[story](domains/story/README.md)** — writing fiction, in any language.
- **[code](domains/code/README.md)** — working in a software repo, in any language.
- **[music](domains/music/README.md)** — producing music: checking an exported mix against references.
- **[3d](domains/3d/README.md)** — making 3D models: a turntable reference, then the model in Blender.

[日本語](README.ja.md)

## Getting started

You need `git`, `curl` and [mise](https://mise.jdx.dev).

1. Put `skill-kit` in `~/.local/bin`.

   ```sh
   curl -fsSL https://raw.githubusercontent.com/omni-stove/skill-kit/main/install.sh | sh
   ```

2. In the target git repo, sync a domain.

   ```sh
   skill-kit code sync     # or game / story / music / 3d
   ```

3. Run the `init` skill. In a game repo, also run the `setup` skill.
4. From then on, ask the `guide` skill what to use for what you want, or what to do next.

Anyone who clones the repo runs `make setup`, and `make update` for the latest kit.

## Changing a skill for one repo only

Put a real file of the same name where the kit's link is
(e.g. `.claude/skills/<name>/`). Sync leaves it alone.

## Changing the hooks for one repo only

The first sync registers the kit's hooks in `.claude/settings.json` and
`.codex/hooks.json`. Edit or remove them there: later syncs and updates leave both files alone.

It also copies `llm-instruction-rules.sh`, which shows the agent the writing rules when it edits
an instruction file, into `.claude/hooks/`. The copy is the repo's own: commit it, and edit it to
choose which files it covers. Later syncs and updates do not overwrite it.

## Experimental skills

A skill on trial goes in `domains/<domain>/experimental/skills/<name>/`.
It syncs with the domain like any other skill.

## Working on the kit

Run `make setup` after cloning and `make update` to pull and re-sync.
