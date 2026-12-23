#!/usr/bin/env bats
# start.sh, faces.sh and render.sh through a stub curl and uv: the base taken, the faces' requests,
# and the next steps printed; inspect_base.py on a small VRM. render.py itself needs bpy and is not
# run here.

setup() {
  DIR="$BATS_TEST_DIRNAME"
  work="$BATS_TEST_TMPDIR/work"
  mkdir -p "$work/bin" "$work/models/mio/ref"
  cd "$work" || exit
  for v in front left back right; do echo png > "models/mio/ref/$v.png"; done
  printf '[tools]\nuv = "0"\n' > mise.toml
  jq -n --arg d "$(printf IMG | base64)" '{data: [{b64_json: $d}]}' > image.json
  cat > bin/curl <<'STUB'
#!/bin/sh
out= data= url=
while [ $# -gt 0 ]; do
  case $1 in -o) out=$2; shift ;; --data-binary) data=${2#@}; shift ;; https://*) url=$1 ;; esac
  shift
done
echo "$url" >> urls
[ -z "$data" ] || jq -r '.prompt, (.images | length)' "$data" >> prompts
case $url in *api.openai.com*) cp image.json "$out" ;; *) echo tampered > "$out" ;; esac
STUB
  cat > bin/uv <<'STUB'
#!/bin/sh
[ ! -e fail ] || { echo "ValueError: boom"; exit 1; }
printf 'noise\n@height\t1.6 m\n'
STUB
  chmod +x bin/curl bin/uv
  PATH="$work/bin:$PATH"
  export OPENAI_API_KEY=k XDG_CACHE_HOME="$work/cache"
}

@test "start.sh asks for the base, then takes the user's file and goes on to the faces" {
  run sh "$DIR/start.sh" mio
  [ "$status" -eq 0 ]
  [[ "$output" == *"start.sh mio <female|male>"* ]]
  echo mine > my.vrm
  run sh "$DIR/start.sh" mio my.vrm
  [ "$status" -eq 0 ]
  [ "$(cat models/mio/base.vrm)" = mine ]
  [[ "$output" == *"faces.sh mio"* ]]
  mkdir models/mio/ref/faces
  run sh "$DIR/start.sh" mio
  [[ "$output" == *"write models/mio/avatar.py"* ]]
}

@test "start.sh refuses a sample that is not the one expected" {
  run sh "$DIR/start.sh" mio female
  [ "$status" -eq 1 ]
  [[ "$output" == *"not the file expected"* ]]
  [ ! -e models/mio/base.vrm ] && [ -z "$(ls cache/skill-kit)" ]
}

@test "start.sh fails without the views or uv in mise.toml" {
  : > mise.toml
  run sh "$DIR/start.sh" mio female
  [ "$status" -eq 1 ]
  [[ "$output" == *"uv is not listed"* ]]
  rm models/mio/ref/left.png
  run sh "$DIR/start.sh" mio female
  [ "$status" -eq 1 ]
  [[ "$output" == *"left.png"* ]]
}

@test "faces.sh draws the calm face, then five expressions from it" {
  run sh "$DIR/faces.sh" mio
  [ "$status" -eq 0 ]
  [ "$(find models/mio/ref/faces -name '*.png' | wc -l)" -eq 6 ]
  [ "$(grep -c images/edits urls)" -eq 6 ]
  grep -q 'with this expression.*: surprised' prompts
}

@test "faces.sh adds one expression, putting the one it replaces aside" {
  run sh "$DIR/faces.sh" mio smug
  [ "$status" -eq 1 ]
  sh "$DIR/faces.sh" mio
  sh "$DIR/faces.sh" mio smug 'one brow up'
  grep -q 'one brow up' prompts
  run sh "$DIR/faces.sh" mio smug
  [ "$status" -eq 0 ]
  [ -f models/mio/ref/faces/old/smug-1.png ] && [ -f models/mio/ref/faces/smug.png ]
}

@test "render.sh prints the data lines alone, and the importer in a game repo" {
  run sh "$DIR/render.sh" mio
  [ "$status" -eq 1 ]
  touch models/mio/base.vrm models/mio/avatar.py
  run sh "$DIR/render.sh" mio
  [ "$status" -eq 0 ]
  [[ "$output" == "height"*"models/mio/mio.vrm"* ]] && [[ "$output" != *noise* ]]
  mkdir -p .agents/refs
  printf 'engine_name() { echo "Godot 4"; }\nsource_root() { echo game; }\n' > .agents/refs/engine.sh
  run sh "$DIR/render.sh" mio
  [[ "$output" == *"game/Models/mio/"*"godot-vrm"* ]]
  touch fail
  run sh "$DIR/render.sh" mio
  [ "$status" -eq 1 ]
  [[ "$output" == *"ValueError: boom"* ]]
}

@test "inspect_base.py prints the license, meshes and expressions, and refuses another file" {
  python3 - <<'PY'
import json, struct
data = {"nodes": [{"name": "Face", "mesh": 0}], "materials": [{"name": "SKIN"}],
        "meshes": [{"name": "Face.baked", "primitives": [{"material": 0, "extras": {"targetNames": ["Face.MTH_A"]}}]}],
        "extensions": {"VRM": {"meta": {"licenseName": "CC0", "commercialUssageName": "Allow"},
                               "blendShapeMaster": {"blendShapeGroups": [{"name": "Joy"}]}}}}
body = json.dumps(data).encode()
open("a.vrm", "wb").write(b"glTF" + struct.pack("<II", 2, 20 + len(body)) + struct.pack("<I", len(body)) + b"JSON" + body)
PY
  run python3 "$DIR/inspect_base.py" a.vrm
  [ "$status" -eq 0 ]
  [[ "$output" == *"CC0"*"Face"*"SKIN"*"MTH_A"*"Joy"* ]]
  echo not a vrm file at all > b.vrm
  run python3 "$DIR/inspect_base.py" b.vrm
  [ "$status" -eq 1 ]
}
