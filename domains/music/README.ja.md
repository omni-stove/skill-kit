# music

音楽制作のためのスキル。書き出したミックスを、出す前に確認する。
`skill-kit music sync` のあと `init` を実行して使い始める。

## 流れ

```mermaid
flowchart TD
  export[ミックスとキック・ベースの<br/>ステムを書き出す] --> check[mix-check<br/>リファレンス曲と比べる]
  check -- "直す" --> mixfix[DAWでミックスを直す]
  mixfix --> export
  check -- "問題なし" --> done[リリース]
```

## 1. リポジトリの準備

- [init](../../shared/skills/init/README.ja.md)
- [task](../../shared/skills/task/README.ja.md)

## 2. ミックスを確認する

- [mix-check](skills/mix-check/README.ja.md)
