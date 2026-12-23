# create-skill

```mermaid
flowchart TD
  domain{domain clear?}
  domain -- "no" --> ask[/"asks: game, story,<br/>code, music or 3d?"/]
  domain -- "yes" --> similar
  ask --> similar{similar skill exists?}
  similar -- "yes" --> refine[refine that skill]
  similar -- "no" --> write[write the new skill]
  refine --> confirm[confirm only that<br/>skill changed]
  write --> confirm
  confirm --> done[/the skill is ready/]
```
