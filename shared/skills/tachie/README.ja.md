# tachie

```mermaid
flowchart TD
  key{GEMINI_API_KEY か<br/>OPENAI_API_KEY が<br/>設定済み?}
  key -- "いいえ" --> notice[/"プロンプトだけ作ると<br/>伝える"/]
  key -- "はい" --> who
  notice --> who{このプロジェクトの<br/>キャラクター?}
  who -- "そう" --> read[キャラクターの設定を読む]
  who -- "違う" --> ask
  read --> ask[/"依頼からわからなければ<br/>画風と、キーがなければ<br/>タグ形式か文章かを聞く"/]
  ask --> build["英語でプロンプトを作る:<br/>全身、立ち姿、<br/>無地の背景、9:16"]
  build --> out[/"プロンプト + タグ形式なら<br/>ネガティブプロンプト +<br/>設定にない細部"/]
  out -- "直して" --> build
  out -- "キーがあり、<br/>生成して" --> gen[images/tachie/ に<br/>画像を保存]
  gen --> saved[/保存先/]
  saved -- "直して" --> build
```
