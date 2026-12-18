# staging

```mermaid
flowchart TD
  check[check each scene's<br/>description, and its narration<br/>by the guard, overridden by<br/>author-rules.md at the repo root]
  check --> report[/findings with<br/>line numbers/]
  report -- "user asks to fix" --> fix[fix the chosen findings]
  fix --> done[/"what was fixed, what was<br/>left and why, options<br/>for the user to pick"/]
```
