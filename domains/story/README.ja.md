# story

小説を書くためのスキル。設定、プロット、執筆、チェック、コンテスト審査。
`skill-kit story sync` のあと `init` を実行して使い始める。

## 流れ

```mermaid
flowchart TD
  settings[character / world / item] --> outline[outline]
  outline --> plot[plot]
  outline --> split
  finished[書き上げた作品全体] --> reverse[reverse<br/>全体のプロットと<br/>章ごとの台本に分ける]
  reverse --> rewrite[reverse-write<br/>プロットで書き、<br/>台本に合わせて直す]
  rewrite --> checks
  memo[構成案やメモ] --> split[split-plot]
  outline --> draft[draft<br/>ざっくりプロットから全体を]
  draft -- "採用" --> write
  plot --> write
  split --> write[write<br/>書いてからguardで直す]
  write --> checks[本文をチェック]
  checks -- "修正" --> write
  checks --> synopsis[synopsis]
  synopsis --> judge[judge / judge-full]
  checks --> translate[translate<br/>translate-check]
```

## 1. 設定

- [character](../../shared/skills/character/README.ja.md)
- [world](../../shared/skills/world/README.ja.md)
- [item](../../shared/skills/item/README.ja.md)

## 2. プロット

- [outline](../../shared/skills/outline/README.ja.md)
- [plot](skills/plot/README.ja.md)
- [split-plot](skills/split-plot/README.ja.md)
- [reverse](skills/reverse/README.ja.md)
- [shorts-plot](skills/shorts-plot/README.ja.md)

## 3. 執筆

- [write](skills/write/README.ja.md)
- [draft](skills/draft/README.ja.md)
- [reverse-write](skills/reverse-write/README.ja.md)
- [load](../../shared/skills/load/README.ja.md)

## 4. チェックと修正

- [check](skills/check/README.ja.md)
- [proofread](skills/proofread/README.ja.md)
- [dupcheck](skills/dupcheck/README.ja.md) / [dupcheck-all](skills/dupcheck-all/README.ja.md)
- [unnatural](skills/unnatural/README.ja.md)
- [analyze](skills/analyze/README.ja.md)
- [staging](skills/staging/README.ja.md) / [staging-all](skills/staging-all/README.ja.md)
- [format-check](skills/format-check/README.ja.md) / [format-check-all](skills/format-check-all/README.ja.md)
- [line-break](skills/line-break/README.ja.md)
- [layman](skills/layman/README.ja.md)
- [clarify](skills/clarify/README.ja.md)

## 5. 他人の目で読む

- [read](skills/read/README.ja.md) / [read-through](skills/read-through/README.ja.md)
- [digest](skills/digest/README.ja.md) / [digest-through](skills/digest-through/README.ja.md)

## 6. 梗概とコンテスト

`judge` や `judge-full` の前に、コンテストの規定を会話で渡す。
`.agents/refs/contest-rules/` にいくつかの賞の規定がある。

- [synopsis](skills/synopsis/README.ja.md)
- [judge](skills/judge/README.ja.md)
- [judge-full](skills/judge-full/README.ja.md)

## 7. 翻訳と素材

- [translate](skills/translate/README.ja.md)
- [translate-check](skills/translate-check/README.ja.md)
- [tachie](../../shared/skills/tachie/README.ja.md)
- [background](../../shared/skills/background/README.ja.md)
- [bgm](../../shared/skills/bgm/README.ja.md)

## 8. 実験中

試している途中のスキル。`experimental/skills/` にある。

- [write-gemini](experimental/skills/write-gemini/README.ja.md)
