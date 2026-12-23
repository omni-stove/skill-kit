# reverse

```mermaid
flowchart TD
  input[a whole finished story:<br/>one file or a directory] --> exists{files of an<br/>earlier run?}
  exists -- "yes" --> ask[/asks: overwrite them, or write<br/>only the missing scripts?/]
  ask -- "overwrite" --> whole
  ask -- "only the missing" --> take
  exists -- "no" --> whole[reads the whole story<br/>and divides it into chapters]
  whole --> plot[/"rewrite/plot.md: a rough plot of<br/>the whole story, which can be<br/>followed from this file alone"/]
  plot --> take[takes each chapter's<br/>lines and flow]
  take --> script[/"rewrite/script/&lt;n&gt;.md per chapter:<br/>the lines word for word and<br/>the flow, to fix the rewrite by"/]
  script --> reply[/"files written + lines whose<br/>speaker is open"/]
```
