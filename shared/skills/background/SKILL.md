---
name: background
description: Build an image-generation prompt for a background or scenery image.
---

Run `.agents/skills/background/refs.sh`

The user supplies the location or scene.

When it is from this project's story, read `README.md` and the `world/` files that describe the location, and for a scene from the story its plot file under `story/plot/`; otherwise build the prompt from the description alone.

Framing is fixed: scenery only, no people, wide shot, aspect ratio 16:9. Take time of day, weather, and season from the scene; default to daylight and clear weather.

Follow the loaded rules to question, build, and output the prompt.
