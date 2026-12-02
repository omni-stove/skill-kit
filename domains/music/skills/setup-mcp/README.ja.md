# setup-mcp

```mermaid
flowchart TD
  add[プロジェクトのMCPサーバーに<br/>abletonを追加<br/>テレメトリーはオフ] --> install{Remote Scriptを<br/>Liveに入れられた?}
  install -- "いいえ" --> err[/エラーと直し方/]
  install -- "はい" --> tools{このセッションで<br/>abletonのツールが使える?}
  tools -- "いいえ" --> steps[/"Liveを再起動し、Control Surfaceに<br/>AbletonMCPを選び、<br/>セッションを再起動する"/]
  tools -- "はい" --> try[/開いているセットの<br/>テンポとトラック数/]
  steps --> undo[/元に戻す方法/]
  try --> undo
```
