#!/bin/sh
# Sourced by start.sh and render.sh. find_blender prints Blender's path, or exits 1 without one.
find_blender() {
  command -v blender && return
  _app=/Applications/Blender.app/Contents/MacOS/Blender
  [ -x "$_app" ] && echo "$_app" && return
  echo "model-3d: Blender not found; have the user install it or put blender on PATH, then run this again" >&2
  exit 1
}
