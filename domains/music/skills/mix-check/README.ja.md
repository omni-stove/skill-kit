# mix-check

```mermaid
flowchart TD
  input[/"ミックス + あればリファレンス曲と<br/>キック・ベースのステム"/] --> measure[ミックスを測る]
  measure --> ref{リファレンスがある?}
  ref -- "ある" --> report[/"リファレンスと比べて<br/>各項目のずれと直し方"/]
  ref -- "ない" --> noref[/"各項目のずれと直し方 +<br/>帯域を比べるリファレンスの依頼"/]
```
