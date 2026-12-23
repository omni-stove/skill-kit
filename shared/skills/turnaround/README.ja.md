# turnaround

```mermaid
flowchart TD
  have{OPENAI_API_KEYが<br/>設定されている?}
  have -- "いいえ" --> key[/"exportするよう頼まれる"/]
  have -- "はい" --> look[/"依頼で決まっていなければ<br/>画風を聞く"/]
  look --> sheet[説明か手持ちの画像から<br/>6面の画像を作る]
  sheet --> sees[/"6面の画像 +<br/>映像にかかる金額"/]
  sees -- "この面を直して" --> one[その面だけ描き直す]
  one --> sees
  sees -- "最初から" --> sheet
  sees -- "OK<br/>（FAL_KEYとffmpegがあれば）" --> video[前後左右の4面を通る<br/>ターンテーブル映像を作る]
  video --> holds{一周とおして<br/>形が崩れていない?}
  holds -- "いいえ" --> again[/"崩れた4分の1周を<br/>有料で作り直すか聞く"/]
  again -- "はい" --> video
  holds -- "はい" --> out[/"models/&lt;name&gt;/ref/ に<br/>6面の画像、turntable.mp4、コマ画像"/]
```
