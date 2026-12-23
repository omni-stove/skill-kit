# model-3d

```mermaid
flowchart TD
  ref{turntable video<br/>made?}
  ref -- "no" --> stop[/"told to make it first"/]
  ref -- "several, none named" --> ask[/"asks which model"/]
  ref -- "yes" --> build
  ask --> build[the model is built in Blender<br/>to fit the views]
  build --> out[/"models/&lt;name&gt;/&lt;name&gt;.blend, .glb, .fbx<br/>+ comparisons with the views and frames<br/>+ what still differs"/]
  out -- "revise" --> build
  out -- "accept, in a game repo" --> engine[/"copied into the<br/>engine's source folder"/]
```
