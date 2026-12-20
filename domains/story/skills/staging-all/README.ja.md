# staging-all

```mermaid
flowchart TD
  files{ファイルはいくつ?}
  files -- "1つ" --> one[シーンの描写をチェックし<br/>地の文をguardでチェック<br/>リポジトリ直下のauthor-rules.mdが<br/>あればそちらを優先]
  files -- "複数" --> many[すべてのファイルを同じように<br/>並行してチェック]
  one --> ask
  many --> ask[/"ファイルごとの指摘 +<br/>どれを直すかを聞く:<br/>すべてか上位3件"/]
  ask --> fix[選んだ指摘を直す]
  fix --> trim[直したファイルを読み直し<br/>必要以上に足した<br/>ところを削る]
  trim --> opts[/修正案ごとに<br/>どれにするかを聞く/]
  opts --> done[/結果/]
```
