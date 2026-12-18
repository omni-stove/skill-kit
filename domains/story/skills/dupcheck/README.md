# dupcheck

```mermaid
flowchart TD
  detect[detect overlapping<br/>expressions in the file]
  detect --> report[/"overlaps by severity:<br/>High, Medium, Low"/]
  report --> fix[fix every High<br/>and Medium overlap,<br/>following author-rules.md<br/>at the repo root if it exists]
  fix --> recheck[check the edited file<br/>again and fix once more]
  recheck --> reread[reread the file and<br/>restore broken lines]
  reread --> done[/"fixed, remaining,<br/>unfixable, restored lines"/]
```
