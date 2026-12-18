# format-check-all

```mermaid
flowchart TD
  input[list the .txt files<br/>in the given directory<br/>or the given file's]
  input --> count{how many files?}
  count -- "one" --> one[fix mechanical issues,<br/>by author-format.sh at the repo<br/>root when it exists,<br/>and check the file by the rules,<br/>overridden by author-rules.md<br/>at the repo root]
  count -- "several" --> many[fix mechanical issues<br/>and check each file<br/>the same way in parallel]
  one --> report
  many --> report[/"lines with issues per file:<br/>line number + quote"/]
  report --> issues{issues found?}
  issues -- "yes" --> ask[/"asks: fix them?"/]
  ask -- "yes" --> apply[fix the lines]
```
