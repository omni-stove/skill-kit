# background

```mermaid
flowchart TD
  key{GEMINI_API_KEY か<br/>OPENAI_API_KEY が<br/>設定済み?}
  key -- "いいえ" --> notice[/"プロンプトだけ作ると<br/>伝える"/]
  key -- "はい" --> scene
  notice --> scene{このプロジェクトの<br/>物語のシーン?}
  scene -- "はい" --> read[場所の設定と<br/>プロットを読む]
  scene -- "いいえ" --> ask
  read --> ask[/"依頼で決まっていなければ<br/>画風と、キーがなければ<br/>出力形式を聞く"/]
  ask --> build["プロンプトを作る:<br/>風景のみ、人物なし、<br/>引きの構図、16:9"]
  build --> out[/"プロンプト（タグ形式なら<br/>+ ネガティブプロンプト）<br/>+ 設定にない細部"/]
  out -- "直して" --> build
  out -- "キーがあり、<br/>生成して" --> gen[images/background/ に<br/>画像を保存]
  gen --> saved[/保存先/]
  saved -- "直して" --> build
```
