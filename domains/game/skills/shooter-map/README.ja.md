# shooter-map

```mermaid
flowchart TD
  mode{キャンペーンか対戦か?<br/>repoとレイアウトファイルで<br/>分からなければ聞く}
  mode --> exists{このマップの<br/>レイアウトファイルがある?}
  exists -- "ない・キャンペーン" --> askc[/戦闘の数とプレイ時間は<br/>repoにあっても確認して決め、テーマ、<br/>エンジンのバージョン、<br/>独自のプレイヤー操作の有無を聞く/]
  exists -- "ない・対戦" --> askp[/チームの人数、広さ、テーマ、<br/>エンジンのバージョン、<br/>独自のプレイヤー操作の有無を聞く/]
  askc --> layoutc[戦闘エリアと連結通路で<br/>一本のルートを組む]
  layoutc --> cut[/見るだけの場面はマップから外して<br/>カットシーンへ回す（置き場所が<br/>repoになければ聞く）/]
  askp --> layoutp[レーンとスポーンを<br/>対称に組む]
  cut --> top
  layoutp --> top
  exists -- "ある" --> edit[ユーザーの指示どおりに<br/>レイアウトを直す（戦闘の数とプレイ時間の<br/>ないキャンペーンは先に決める）]
  edit --> top[/レイアウトファイルと、上・正面・横から見た図と<br/>立体図をまとめたSVGを書き出す（色は<br/>docs/design/map-style.json）。キャンペーンは<br/>移動時間と戦闘が目標に届くまでルートを延ばす/]
  top -- "修正" --> edit
  top -- "OK" --> build[グレーボックスを生成]
  build --> how{エディタを<br/>Computer Useで操作できる?}
  how -- "できる" --> walk[各レーンを歩き、キャンペーンは初見の<br/>つもりでルートを歩き、射線を撮る]
  how -- "できない" --> hand[/行けない場所を直し<br/>歩いての確認をユーザーに渡す/]
  walk --> fix[レイアウトファイルを直して<br/>再生成]
  hand --> fix
  fix --> settled[/レイアウトは固まった?/]
  settled -- "いいえ" --> how
  settled -- "はい" --> done[/グレーボックスのマップ/]
```
