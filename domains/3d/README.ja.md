# 3d

3Dモデル制作のためのスキル。説明や画像からターンテーブルの資料を作り、それを見てBlenderでモデルを作る。キャラクターはVRMにもできる。
`skill-kit 3d sync` のあと `init` を実行して使い始める。

画像に `OPENAI_API_KEY` と `uv`、映像に `FAL_KEY` と `ffmpeg`、モデルにBlenderが要る。
VRMは `OPENAI_API_KEY` と `uv` だけで作れる。

## 流れ

```mermaid
flowchart TD
  idea[説明か画像] --> turn[turnaround<br/>6面の画像とターンテーブル映像]
  turn --> model[model-3d<br/>Blenderでモデルを作る]
  turn -- "ゲームのキャラクター" --> vrm[vrm<br/>表情、揺れもの、骨]
  vrm --> avatar[.vrm]
  model -- "資料がおかしい" --> turn
  model --> done[.blend・.glb・.fbx]
```

## 1. リポジトリの準備

- [init](../../shared/skills/init/README.ja.md)
- [task](../../shared/skills/task/README.ja.md)

## 2. モデルを作る

- [turnaround](../../shared/skills/turnaround/README.ja.md)
- [model-3d](../../shared/skills/model-3d/README.ja.md)
- [vrm](../../shared/skills/vrm/README.ja.md)
