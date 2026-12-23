# vrm

```mermaid
flowchart TD
  views{キャラクターの<br/>4面の画像がある?}
  views -- "ない" --> stop[/"先に作るよう言われる"/]
  views -- "ある" --> base[素体を用意する:<br/>CC0のサンプルか手持ちのVRM]
  base -- "手持ち" --> license[/"改変してゲームで使える<br/>ライセンスか聞かれる"/]
  base -- "サンプル" --> faces
  license -- "使える" --> faces[真顔と5つの表情の<br/>画像を作る]
  faces --> see[/"表情の画像"/]
  see -- "直して・表情を足して" --> faces
  see -- "OK" --> who[/"作者名と、他の人に許す<br/>使い方を聞く"/]
  who --> build[素体をキャラクターに<br/>作り変える]
  build --> out[/"models/&lt;name&gt;/&lt;name&gt;.vrm<br/>+ 画像・表情との比較 + 4つのポーズ<br/>+ 残った違い"/]
  out -- "直して" --> build
  out -- "OK（ゲームのリポジトリ）" --> engine[/"エンジンのソースのフォルダに<br/>コピー + 必要なアドオンの案内"/]
```
