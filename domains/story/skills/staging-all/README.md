# staging-all

```mermaid
flowchart TD
  files{how many files?}
  files -- "one" --> one[check the file's scenes, and<br/>its narration by the guard,<br/>overridden by author-rules.md<br/>at the repo root]
  files -- "several" --> many[check every file<br/>the same way in parallel]
  one --> ask
  many --> ask[/"findings by file +<br/>asks: which to fix?<br/>all or top 3"/]
  ask --> fix[fix the chosen findings]
  fix --> trim[reread each edited file<br/>and cut what the fixes<br/>added beyond need]
  trim --> opts[/asks about each<br/>set of fix options/]
  opts --> done[/results/]
```
