# model-3d

```mermaid
flowchart TD
  ref{ターンテーブル映像が<br/>ある?}
  ref -- "ない" --> stop[/"先に作るよう言われる"/]
  ref -- "複数あり、指定なし" --> ask[/"どのモデルか聞く"/]
  ref -- "ある" --> build
  ask --> build[画像に合わせて<br/>Blenderでモデルを作る]
  build --> out[/"models/&lt;name&gt;/&lt;name&gt;.blend・.glb・.fbx<br/>+ 画像・コマとの比較<br/>+ 残った違い"/]
  out -- "直して" --> build
  out -- "OK（ゲームのリポジトリ）" --> engine[/"エンジンのソースの<br/>フォルダにコピーされる"/]
```
