# delegate

```mermaid
flowchart TD
  task[task] --> preview[/planned and reused issues:<br/>task, type, files, waits;<br/>a final wiring issue for new behavior;<br/>a 残り作業 issue waiting on the rest,<br/>and, when the user has steps,<br/>a last manual issue waiting on it/]
  preview --> single{one bug or<br/>implementation issue<br/>is the whole split?}
  single -- "yes" --> origin1{task came from<br/>an existing issue?}
  origin1 -- "yes" --> labeled[task added to that issue,<br/>which gets the label]
  origin1 -- "no" --> lone[one issue filed]
  labeled --> lonereport[/the issue and what it does/]
  lone --> lonereport
  single -- "no" --> origin{task came from<br/>an existing issue?}
  origin -- "yes" --> existing[plan added to that issue]
  origin -- "no" --> parent[parent issue created]
  existing --> reused[reused issues<br/>made its children]
  parent --> reused
  reused --> issues[child issues filed,<br/>assigned like the parent]
  issues --> kind{manual issue?}
  kind -- "yes" --> manual[user gets the steps and checks<br/>of the whole task, to do by hand<br/>once the 残り作業 issue closes]
  kind -- "no" --> wait{blocked by another issue?}
  wait -- "yes" --> later[unlabeled until<br/>its blockers close]
  wait -- "no" --> worker{ISSUE_WORKER=off?}
  worker -- "yes" --> local[unlabeled issue<br/>for local work]
  worker -- "no" --> now[labeled issue<br/>for the worker]
  issues --> any{any child<br/>besides manual?}
  any -- "yes" --> leftover[one 残り作業 issue: collects what<br/>the others leave unimplemented,<br/>settled once all but manual close]
  any -- "no" --> report
  leftover --> report
  manual --> report[/parent link, child issues,<br/>waits, the 残り作業 and<br/>manual issues<br/>and reused issues/]
  later --> report
  local --> report
  now --> report
```
