# reverse-write

```mermaid
flowchart TD
  input[rewrite/ made by reverse:<br/>plot.md and script/&lt;n&gt;.md] --> exists{chapters of an<br/>earlier run?}
  exists -- "yes" --> ask[/asks: write all afresh, or go on<br/>with the missing chapters?/]
  ask --> neon
  exists -- "no" --> neon[DRAFT_GEMINI_MODEL writes each<br/>chapter in order from the plot<br/>and the chapters so far<br/>default gemini-4-neon]
  neon --> draft[/"rewrite/draft/&lt;n&gt;.txt per chapter"/]
  draft --> revise[each chapter is fixed by its script:<br/>the lines word for word and the flow]
  revise --> reply[/"rewrite/&lt;n&gt;.txt written +<br/>what could not be settled.<br/>y: finish<br/>or point out what is wrong"/]
  reply -- "fix" --> fix[fixed as pointed out]
  fix --> reply
```
