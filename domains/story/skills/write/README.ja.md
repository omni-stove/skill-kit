# write

```mermaid
flowchart TD
  input{入力ファイルは?}
  input -- "プロット" --> exists{本文ファイルがある?}
  exists -- "ある" --> ask[/上書きするか聞く/]
  ask -- "しない" --> stop[終了]
  ask -- "する" --> key
  exists -- "ない" --> key{GEMINI_API_KEYが<br/>設定されている?}
  key -- "いる" --> gemini[WRITE_GEMINI_MODELが<br/>プロットだけから書く<br/>既定はgemini-4-neon]
  key -- "いない" --> write[プロットだけを読んで<br/>guardなしで全Sceneを書く]
  gemini -- "失敗" --> without[/"理由を伝え、Geminiなしで<br/>書くか聞く"/]
  without -- "書かない" --> stop
  without -- "書く" --> write
  gemini --> check
  write --> check[ファイルをguardでチェックして直す<br/>リポジトリ直下のauthor-rules.mdが<br/>あればそちらを優先し<br/>author-format.shがあれば整形にも使う]
  input -- "本文:<br/>ユーザーの指示<br/>どおりに修正" --> check
  check --> reply[/"完了 + ユーザーの<br/>判断に任せる指摘<br/>y: 終了<br/>または修正内容を指示"/]
  reply -- "修正" --> check
```
