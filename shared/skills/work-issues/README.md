# work-issues

```mermaid
flowchart TD
  scan[check the open sub-issues<br/>of the parent issue named]
  scan --> kind{the sub-issue?}
  kind -- "blockers all completed" --> start[a worktree and branch per issue,<br/>assigned to the user:<br/>one agent each, in parallel,<br/>reads its comments too and implements it]
  kind -- "a blocker still open" --> waiting[leave it waiting]
  kind -- "a blocker closed<br/>as not planned" --> ask[/asks: start it<br/>as it stands?/]
  kind -- "manual" --> manual[the user's to do by hand]
  kind -- "labeled for the worker" --> worker[left to the worker]
  ask -- "yes" --> start
  ask -- "no" --> waiting
  start --> question{the agent needs a decision,<br/>or cannot do what is needed?}
  question -- "yes" --> answer[/asks the user/]
  answer --> start
  question -- "no" --> todo{anything to do?}
  todo -- "no" --> close[comment the reasons and<br/>close it as completed]
  kind -- "a 残り作業 with no comment,<br/>its blockers all closed" --> blank[close it as completed]
  blank --> scan
  close --> scan
  todo -- "yes: opens a PR" --> unimpl{anything left<br/>unimplemented?}
  unimpl -- "yes" --> note[commented on the 残り作業 issue,<br/>or told to the user without one]
  note --> pr
  unimpl -- "no" --> pr[wait on the PR]
  pr -- "CI is still running<br/>or fixing it itself" --> pr
  pr -- "after CI finished: review thread<br/>or failing check; or a conflict" --> fix[the agent fixes and pushes]
  fix --> pr
  pr -- "merged" --> stop[stop the agent,<br/>remove the worktree]
  stop --> scan
  pr -- "closed unmerged" --> closed[/the PR closed unmerged/]
  waiting --> report[/"nothing can start: the manual ones<br/>to do by hand + the waiting ones<br/>with what they still wait on +<br/>the ones left to the worker"/]
  manual --> report
  worker --> report
  scan -- "all closed" --> done[/every sub-issue is closed/]
```
