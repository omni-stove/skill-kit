# work-issues

```mermaid
flowchart TD
  scan[指定した親Issueの<br/>オープンなサブIssueを調べる]
  scan --> kind{サブIssueは?}
  kind -- "ブロックしている<br/>Issueがすべて完了" --> start[Issueごとにワークツリーと<br/>ブランチを作り自分にアサイン:<br/>1つずつエージェントが並列に<br/>コメントも読んで実装する]
  kind -- "ブロックしている<br/>Issueがまだオープン" --> waiting[待ちのまま]
  kind -- "見送りでクローズされた<br/>ブロックがある" --> ask[/聞く: このまま<br/>着手する?/]
  kind -- "manual" --> manual[ユーザーが手でやるもの]
  kind -- "ワーカーのラベル付き" --> worker[ワーカーに任せる]
  ask -- "する" --> start
  ask -- "しない" --> waiting
  start --> question{エージェントに判断が要る、または<br/>必要だができないものがある?}
  question -- "要る" --> answer[/ユーザーに聞く/]
  answer --> start
  question -- "要らない" --> todo{やることが<br/>ある?}
  todo -- "ない" --> close[理由をコメントし<br/>完了として閉じる]
  kind -- "コメントのない残り作業で、ブロックしている<br/>Issueがすべてクローズ" --> blank[完了として閉じる]
  blank --> scan
  close --> scan
  todo -- "ある: PRを出す" --> unimpl{実装しなかった<br/>要求がある?}
  unimpl -- "ある" --> note[残り作業Issueにコメント。<br/>なければユーザーに伝える]
  note --> pr
  unimpl -- "ない" --> pr[PRを待つ]
  pr -- "CIが実行中・<br/>CIが自分で直している" --> pr
  pr -- "CIが終わっても残る指摘・<br/>失敗したチェック、<br/>またはコンフリクト" --> fix[エージェントが直してプッシュ]
  fix --> pr
  pr -- "マージされた" --> stop[エージェントを止め<br/>ワークツリーを消す]
  stop --> scan
  pr -- "マージされずに<br/>クローズ" --> closed[/PRがマージされずに<br/>クローズされた/]
  waiting --> report[/"着手できるものがない:<br/>手でやるmanualのIssue +<br/>待ちのIssueとまだ待つもの +<br/>ワーカーに任せたIssue"/]
  manual --> report
  worker --> report
  scan -- "すべてクローズ" --> done[/サブIssueはすべてクローズ済み/]
```
