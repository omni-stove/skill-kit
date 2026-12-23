---
name: turnaround
description: Make the views and the turntable video a 3D model is built from.
---

Run `.agents/skills/turnaround/refs.sh`

When the subject is from this project, read its file under `characters/`, `items/` or `world/`. Take each thing that would be a separate model through the steps below under its own name.

Write the prompt in prose by the loaded rules, and generate from it in place of showing it: the subject, its pose, its style and one background color it does not contain, without framing, light or angles. Choose the pose and the front that show the most of its shape with its parts clear of each other: a body in A-pose with a neutral face and empty hands, anything else at rest and closed. With an image from the user, write what to keep of it and what to change.

Pipe the prompt to `.agents/skills/turnaround/scripts/sheet.sh <the subject in lowercase ASCII, hyphenated> <tall|wide> <quarter|bottom> [the user's image]`, choosing the shape that holds the subject from every side, and bottom when its underside will be seen.
