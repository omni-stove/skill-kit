#!/bin/sh
# Sourced by source.sh, neon.sh and finish.sh for the paths a plot file drafts into:
#   draft_out <plot file>      the draft, draft/<plot's stem>.txt
#   draft_events <plot file>   the record of the story so far, draft/.<stem>.events.md
draft_out() {
  _s=$(basename -- "$1")
  printf 'draft/%s.txt\n' "${_s%.*}"
}
draft_events() {
  _s=$(basename -- "$1")
  printf 'draft/.%s.events.md\n' "${_s%.*}"
}
