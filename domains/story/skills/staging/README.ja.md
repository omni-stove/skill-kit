# staging

```mermaid
flowchart TD
  check[シーンごとに描写をチェックし<br/>地の文をguardでチェック<br/>リポジトリ直下のauthor-rules.mdが<br/>あればそちらを優先]
  check --> report[/行番号付きの指摘/]
  report -- "ユーザーが修正を指示" --> fix[選んだ指摘を直す]
  fix --> done[/"直したもの、残したものと<br/>その理由、ユーザーが<br/>選ぶ修正案"/]
```
