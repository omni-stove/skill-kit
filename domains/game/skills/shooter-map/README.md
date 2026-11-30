# shooter-map

```mermaid
flowchart TD
  mode{campaign or competitive?<br/>asks if the repo and<br/>layout file do not say}
  mode --> exists{layout file for<br/>this map exists?}
  exists -- "no, campaign" --> askc[/settles fights and play time<br/>even if the repo says them;<br/>asks: theme, engine version,<br/>own player controller?/]
  exists -- "no, competitive" --> askp[/asks: team sizes, size,<br/>theme, engine version,<br/>own player controller?/]
  askc --> layoutc[lay out one route<br/>of fights and connectors]
  layoutc --> cut[/scenes the player only watches<br/>go out as cutscenes; asks where<br/>if the repo keeps none/]
  askp --> layoutp[lay out lanes and spawns,<br/>mirrored]
  cut --> top
  layoutp --> top
  exists -- "yes" --> edit[edit the layout as the user says;<br/>a campaign file without fights<br/>and play time settles them first]
  edit --> top[/writes the layout file and an SVG<br/>of the top, front, side and 3D views,<br/>in the colours of docs/design/map-style.json;<br/>a campaign route is lengthened until<br/>its run time and fights meet the target/]
  top -- "revise" --> edit
  top -- "OK" --> build[build the greybox]
  build --> how{editor under<br/>Computer Use?}
  how -- "yes" --> walk[walk each lane, and a campaign route<br/>as a newcomer; screenshot the sightlines]
  how -- "no" --> hand[/fixes unreachable spots,<br/>hands the user the walk check/]
  walk --> fix[fix the layout file<br/>and rebuild]
  hand --> fix
  fix --> settled[/layout settled?/]
  settled -- "no" --> how
  settled -- "yes" --> done[/greybox map in the scene/]
```
