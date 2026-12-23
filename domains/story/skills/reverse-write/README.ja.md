# reverse-write

```mermaid
flowchart TD
  input[reverseが作った rewrite/<br/>plot.md と script/&lt;n&gt;.md] --> exists{前回書いた<br/>章がある?}
  exists -- "ある" --> ask[/全部書き直すか、ない章だけ<br/>続きを書くか聞く/]
  ask --> neon
  exists -- "ない" --> neon[DRAFT_GEMINI_MODELが<br/>プロットとここまでの章から<br/>1章ずつ順に書く<br/>既定はgemini-4-neon]
  neon --> draft[/"章ごとの rewrite/draft/&lt;n&gt;.txt"/]
  draft --> revise[章ごとに台本に合わせて直す<br/>セリフは原文どおり、流れも台本どおり]
  revise --> reply[/"rewrite/&lt;n&gt;.txt 完了 +<br/>決めきれなかった点<br/>y: 終了<br/>またはおかしい所を指摘"/]
  reply -- "指摘" --> fix[指摘どおり直す]
  fix --> reply
```
