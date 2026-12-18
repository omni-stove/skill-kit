# dupcheck

```mermaid
flowchart TD
  detect[ファイル内の<br/>重複表現を検出]
  detect --> report[/"重要度別の重複:<br/>High、Medium、Low"/]
  report --> fix[HighとMediumの<br/>重複をすべて直す<br/>リポジトリ直下のauthor-rules.mdが<br/>あればそれに従う]
  fix --> recheck[直したファイルを再検出し<br/>もう一度だけ直す]
  recheck --> reread[ファイルを読み直し<br/>崩れた行を元に戻す]
  reread --> done[/"修正したもの、残ったもの、<br/>修正不可、戻した行"/]
```
