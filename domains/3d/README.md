# 3d

Skills for making 3D models: a turntable reference from a description or an image, then the model in Blender, or a character as a VRM avatar.
Set a repo up with `skill-kit 3d sync`, then run `init`.

You need `OPENAI_API_KEY` and `uv` for the images, `FAL_KEY` and `ffmpeg` for the video, and Blender for the model.
The avatar needs only `OPENAI_API_KEY` and `uv`.

## Flow

```mermaid
flowchart TD
  idea[a description or an image] --> turn[turnaround<br/>six views and a turntable video]
  turn --> model[model-3d<br/>builds the model in Blender]
  turn -- "character for a game" --> vrm[vrm<br/>expressions, swaying hair, rig]
  vrm --> avatar[.vrm]
  model -- "the reference is wrong" --> turn
  model --> done[.blend, .glb, .fbx]
```

## 1. Repo setup

- [init](../../shared/skills/init/README.md)
- [task](../../shared/skills/task/README.md)

## 2. Making a model

- [turnaround](../../shared/skills/turnaround/README.md)
- [model-3d](../../shared/skills/model-3d/README.md)
- [vrm](../../shared/skills/vrm/README.md)
