# format-check-all

```mermaid
flowchart TD
  input[指定のディレクトリ<br/>または指定ファイルのある<br/>ディレクトリの.txtを並べる]
  input --> count{ファイルは何件?}
  count -- "1件" --> one[機械的な書式を直す<br/>リポジトリ直下のauthor-format.shが<br/>あればそれを使う<br/>ファイルをルールでチェック<br/>リポジトリ直下のauthor-rules.mdが<br/>あればそちらを優先]
  count -- "複数" --> many[機械的な書式を直して<br/>各ファイルを同じように<br/>並行してチェック]
  one --> report
  many --> report[/"ファイルごとの問題のある行:<br/>行番号 + 引用"/]
  report --> issues{問題がある?}
  issues -- "ある" --> ask[/直すかを聞く/]
  ask -- "直す" --> apply[その行を直す]
```
