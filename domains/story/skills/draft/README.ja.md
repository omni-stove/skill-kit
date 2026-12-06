# draft

```mermaid
flowchart TD
  input[全体のざっくりプロット] --> exists{下書きがある?}
  exists -- "ある" --> ask[/上書きするか聞く/]
  ask -- "する" --> neon
  exists -- "ない" --> neon[DRAFT_GEMINI_MODELが<br/>文章の規則なしで書く<br/>既定はgemini-4-neon]
  neon --> events[ここまでの出来事をまとめる]
  events --> finished{プロットの最後まで<br/>書けた?}
  finished -- "まだ: プロット +<br/>ここまでの出来事" --> neon
  finished -- "書けた" --> reply[/"draft/&lt;stem&gt;.txt 完了<br/>y: 終了<br/>またはおかしい所を指摘"/]
  reply -- "指摘" --> fix[指摘どおり直す]
  fix --> reply
```
