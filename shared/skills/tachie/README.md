# tachie

```mermaid
flowchart TD
  key{GEMINI_API_KEY or<br/>OPENAI_API_KEY set?}
  key -- "no" --> notice[/"says it builds<br/>the prompt alone"/]
  key -- "yes" --> who
  notice --> who{character from<br/>this project?}
  who -- "yes" --> read[read their settings]
  who -- "no" --> ask
  read --> ask[/"asks, if not implied:<br/>art style, and without the key<br/>tags or prose"/]
  ask --> build["build the prompt in English:<br/>full body, standing,<br/>plain background, 9:16"]
  build --> out[/"prompt + negative prompt<br/>for tags + details the<br/>settings left open"/]
  out -- "revise" --> build
  out -- "with the key:<br/>generate" --> gen[the image is saved<br/>under images/tachie/]
  gen --> saved[/the saved path/]
  saved -- "revise" --> build
```
