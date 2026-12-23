# game

Skills for game development on any engine (Unity, Godot, Unreal, custom): laying out maps, building, running and fixing
the game, and looking back on a milestone.
Set a repo up with `skill-kit game sync`, run `init`, then `setup`.

## Flow

```mermaid
flowchart TD
  setup[setup<br/>fits the kit to the engine] --> mcp[setup-mcp<br/>optional]
  setup --> impl[implement]
  mcp --> impl
  setup --> map[shooter-map<br/>lays out and greyboxes a map]
  mcp --> map
  map --> beats[map-beats]
  beats --> mode{campaign or competitive?}
  mode -- "campaign" --> enc[shooter-encounter]
  mode -- "competitive" --> spawns[shooter-spawns]
  mode -- "competitive" --> obj[shooter-objectives]
  enc --> pt[playtest]
  spawns --> pt
  obj --> pt
  pt --> art[map-art]
  art --> prof[profile]
  prof --> run
  impl --> run[run]
  run --> broken{does it work?}
  broken -- "compile errors" --> fix[fix]
  broken -- "wrong at runtime" --> logs[logs]
  fix --> run
  logs --> impl
  broken -- "yes, milestone done" --> pm[post-mortem]
```

## 1. Setup

- [setup](skills/setup/README.md)
- [setup-mcp](skills/setup-mcp/README.md)

## 2. Build, run and fix

- [run](skills/run/README.md)
- [fix](skills/fix/README.md)
- [logs](skills/logs/README.md)

## 3. Getting work merged

- [cap](../../shared/skills/cap/README.md)
- [pr](../../shared/skills/pr/README.md)
- [fix-pr](../../shared/skills/fix-pr/README.md)
- [fix-prs](../../shared/skills/fix-prs/README.md)
- [delegate](../../shared/skills/delegate/README.md)
- [unblock](../../shared/skills/unblock/README.md)
- [work-issues](../../shared/skills/work-issues/README.md)
- [automation](../../shared/skills/automation/README.md)

## 4. Looking back

- [post-mortem](skills/post-mortem/README.md)

## Maps

- [shooter-map](skills/shooter-map/README.md)
- [map-beats](skills/map-beats/README.md)
- [map-art](skills/map-art/README.md)
- [shooter-encounter](skills/shooter-encounter/README.md)
- [shooter-spawns](skills/shooter-spawns/README.md)
- [shooter-objectives](skills/shooter-objectives/README.md)
- [playtest](skills/playtest/README.md)
- [profile](skills/profile/README.md)

## 3D models

- [turnaround](../../shared/skills/turnaround/README.md)
- [model-3d](../../shared/skills/model-3d/README.md)
- [vrm](../../shared/skills/vrm/README.md)

## Settings

For a game with a story, [character](../../shared/skills/character/README.md),
[world](../../shared/skills/world/README.md), [item](../../shared/skills/item/README.md) and
[outline](../../shared/skills/outline/README.md) work here too, and
[tachie](../../shared/skills/tachie/README.md) and [background](../../shared/skills/background/README.md)
build image-generation prompts from those settings, and [bgm](../../shared/skills/bgm/README.md) a Suno prompt
for a map's or a scene's music.

## Reading material

- [load](../../shared/skills/load/README.md)
