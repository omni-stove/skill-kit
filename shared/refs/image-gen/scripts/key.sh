#!/bin/sh
# Usage: key.sh
# Prints, from whether GEMINI_API_KEY or OPENAI_API_KEY is set, how the image skill goes on:
# generating the image when the user says so, or building the prompt alone.
set -eu
. "$(dirname -- "$0")/../../prompt.sh"
if [ -n "${GEMINI_API_KEY:-}${OPENAI_API_KEY:-}" ]; then prompt key-set; else prompt no-key; fi
