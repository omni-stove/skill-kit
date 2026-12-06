# delegate

```mermaid
flowchart TD
  task[作業] --> preview[/作成予定・再利用するIssue:<br/>作業・種別・変更ファイル・待ち、<br/>新しい動作は最後に配線するIssue、<br/>他の全部を待つ残り作業Issue、<br/>ユーザーの手順があればそれを待つ<br/>最後のmanual Issue/]
  preview --> single{bugかimplementationの<br/>Issue 1件で済む?}
  single -- "はい" --> origin1{作業の元になった<br/>Issueがある?}
  origin1 -- "ある" --> labeled[そのIssueに作業を追記し<br/>ラベルを付ける]
  origin1 -- "ない" --> lone[Issueを1件登録]
  labeled --> lonereport[/そのIssueと内容/]
  lone --> lonereport
  single -- "いいえ" --> origin{作業の元になった<br/>Issueがある?}
  origin -- "ある" --> existing[そのIssueに計画を追記]
  origin -- "ない" --> parent[親Issueを作成]
  existing --> reused[再利用するIssueを<br/>子にする]
  parent --> reused
  reused --> issues[子Issueを登録し<br/>親と同じ人を担当にする]
  issues --> kind{manual Issue?}
  kind -- "はい" --> manual[作業全体の手順と確認を<br/>残り作業Issueが閉じたあと手元で行う]
  kind -- "いいえ" --> wait{別のIssueを待つ?}
  wait -- "はい" --> later[待ちが終わるまで<br/>ラベルなし]
  wait -- "いいえ" --> worker{ISSUE_WORKER=off?}
  worker -- "はい" --> local[手元で進める<br/>ラベルなしIssue]
  worker -- "いいえ" --> now[ワーカー向けの<br/>ラベル付きIssue]
  issues --> any{manual以外の<br/>子がある?}
  any -- "ある" --> leftover[残り作業Issue:<br/>他で実装しなかったものを集め、<br/>manual以外が閉じたあと一括で決める]
  any -- "ない" --> report
  leftover --> report
  manual --> report[/親へのリンク・子Issue・<br/>待ち・残り作業Issue・manual Issue・<br/>再利用したIssue/]
  later --> report
  local --> report
  now --> report
```
