# unnatural

```mermaid
flowchart TD
  input{file or directory?}
  input -- "file" --> one[check the file's narration,<br/>leaving what author-rules.md<br/>at the repo root allows]
  input -- "directory" --> many[check every file's<br/>narration the same way<br/>in parallel]
  one --> found
  many --> found{issues found?}
  found -- "no" --> none[/no issues/]
  found -- "yes" --> report[/"findings by severity +<br/>asks: which to fix?"/]
  report --> fix[fix the chosen items]
```
