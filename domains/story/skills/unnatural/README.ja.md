# unnatural

```mermaid
flowchart TD
  input{ファイルか<br/>ディレクトリか?}
  input -- "ファイル" --> one[ファイルの地の文をチェック<br/>リポジトリ直下のauthor-rules.mdが<br/>認める書き方は指摘しない]
  input -- "ディレクトリ" --> many[すべてのファイルの<br/>地の文を同じように<br/>並行してチェック]
  one --> found
  many --> found{問題がある?}
  found -- "ない" --> none[/問題なし/]
  found -- "ある" --> report[/"深刻度別の指摘 +<br/>どれを直すかを聞く"/]
  report --> fix[選んだ項目を直す]
```
