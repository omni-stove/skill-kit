# vrm

```mermaid
flowchart TD
  views{character's views<br/>made?}
  views -- "no" --> stop[/"told to make them first"/]
  views -- "yes" --> base[a base body is taken: a CC0 sample<br/>or your own VRM]
  base -- "your own" --> license[/"asked whether its license<br/>allows it"/]
  base -- "sample" --> faces
  license -- "yes" --> faces[a calm face and five<br/>expressions are drawn]
  faces --> see[/"faces"/]
  see -- "revise or add<br/>an expression" --> faces
  see -- "accept" --> who[/"asks the author's name<br/>and what others may do"/]
  who --> build[the base is turned<br/>into the character]
  build --> out[/"models/&lt;name&gt;/&lt;name&gt;.vrm<br/>+ comparisons with the views and faces<br/>+ four poses + what still differs"/]
  out -- "revise" --> build
  out -- "accept, in a game repo" --> engine[/"copied into the engine's source folder<br/>+ the importer to install"/]
```
