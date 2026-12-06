# draft

```mermaid
flowchart TD
  input[a rough plot of the whole story] --> exists{draft exists?}
  exists -- "yes" --> ask[/asks: overwrite it?/]
  ask -- "yes" --> neon
  exists -- "no" --> neon[DRAFT_GEMINI_MODEL writes the story<br/>with no writing rules<br/>default gemini-4-neon]
  neon --> events[the events so far are compacted]
  events --> finished{reached the plot's end?}
  finished -- "no: the plot +<br/>the events so far" --> neon
  finished -- "yes" --> reply[/"draft/&lt;stem&gt;.txt written.<br/>y: finish<br/>or point out what is wrong"/]
  reply -- "fix" --> fix[fixed as pointed out]
  fix --> reply
```
