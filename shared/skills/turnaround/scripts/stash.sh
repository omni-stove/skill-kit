#!/bin/sh
# Sourced by sheet.sh, split.sh and view.sh.
#   stash <ref dir> <image>   moves the image into old/, and for a view the video passes through
#                             deletes what was made from it
stash() {
  case $2 in
    front | left | back | right)
      rm -f "$1"/segments/*"$2"*
      rm -rf "$1/frames" "$1/turntable.mp4" "$1/sheet.png" ;;
  esac
  [ -e "$1/$2.png" ] || return 0
  mkdir -p "$1/old"
  _n=1
  while [ -e "$1/old/$2-$_n.png" ]; do _n=$((_n + 1)); done
  mv "$1/$2.png" "$1/old/$2-$_n.png"
}
