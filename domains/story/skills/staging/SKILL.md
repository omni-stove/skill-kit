---
name: staging
description: Check scene-level description quality in a single story file.
---

Run `.agents/skills/staging/refs.sh <the file path the user gave>`

Read only that file and detect scene-level description quality issues, applying the loaded rules exactly.

Run `.agents/skills/staging/scripts/save.sh <the same path>` with the report on stdin.
