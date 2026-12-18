#!/bin/sh
cat .agents/refs/japanese-web-novel-format.md
[ ! -f author-rules.md ] || { cat .agents/refs/author-override.md; cat author-rules.md; }
