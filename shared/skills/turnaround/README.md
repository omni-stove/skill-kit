# turnaround

```mermaid
flowchart TD
  have{OPENAI_API_KEY<br/>is set?}
  have -- "no" --> key[/"asked to export it"/]
  have -- "yes" --> look[/"asks the art style, if the<br/>request leaves it open"/]
  look --> sheet[six views are drawn from<br/>the description or your image]
  sheet --> sees[/"six views + the price<br/>of the video"/]
  sees -- "revise one" --> one[that view is<br/>drawn again]
  one --> sees
  sees -- "start over" --> sheet
  sees -- "accept, with FAL_KEY<br/>and ffmpeg" --> video[a turntable video is made<br/>through the four<br/>views around it]
  video --> holds{the subject holds<br/>still all around?}
  holds -- "no" --> again[/"asks whether to pay for<br/>the broken quarter again"/]
  again -- "yes" --> video
  holds -- "yes" --> out[/"views, turntable.mp4 and frames<br/>under models/&lt;name&gt;/ref/"/]
```
