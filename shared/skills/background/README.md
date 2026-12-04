# background

```mermaid
flowchart TD
  key{GEMINI_API_KEY or<br/>OPENAI_API_KEY set?}
  key -- "no" --> notice[/"says it builds<br/>the prompt alone"/]
  key -- "yes" --> scene
  notice --> scene{scene from this<br/>project's story?}
  scene -- "yes" --> read[read the location's<br/>settings and plot]
  scene -- "no" --> ask
  read --> ask[/"asks art style, and without<br/>the key format, if the<br/>request leaves them open"/]
  ask --> build["build the prompt:<br/>scenery only, no people,<br/>wide shot, 16:9"]
  build --> out[/"prompt (+ negative prompt<br/>for tag style) + details<br/>the settings left open"/]
  out -- "revise" --> build
  out -- "with the key:<br/>generate" --> gen[the image is saved<br/>under images/background/]
  gen --> saved[/the saved path/]
  saved -- "revise" --> build
```
