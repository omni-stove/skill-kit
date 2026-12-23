# reverse

```mermaid
flowchart TD
  input[書き上げた作品全体<br/>1ファイルまたはディレクトリ] --> exists{前回作った<br/>ファイルがある?}
  exists -- "ある" --> ask[/上書きするか、ない台本だけ<br/>作るか聞く/]
  ask -- "上書き" --> whole
  ask -- "ない分だけ" --> take
  exists -- "ない" --> whole[全体を通して読み、<br/>章に分ける]
  whole --> plot[/"rewrite/plot.md<br/>全体の大まかなプロット。<br/>これだけ読めば話が分かる"/]
  plot --> take[章ごとにセリフと<br/>流れを抜き出す]
  take --> script[/"章ごとの rewrite/script/&lt;n&gt;.md<br/>原文どおりのセリフと流れ。<br/>書き直しをこれに合わせて直す"/]
  script --> reply[/"作成したファイル +<br/>話者がはっきりしないセリフ"/]
```
