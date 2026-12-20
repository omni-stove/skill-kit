#!/bin/sh
[ ! -f author-rules.md ] || { cat .agents/refs/author-override.md; cat author-rules.md; }
