#!/usr/bin/env bats
# start.sh by which references exist, and render.sh through a stub blender: its data lines, its
# failure, and the hand-off into a game repo. render.py itself needs Blender and is not run here.

setup() {
  DIR="$BATS_TEST_DIRNAME"
  work="$BATS_TEST_TMPDIR/work"
  mkdir -p "$work/bin" "$work/models/cup/ref/frames"
  cd "$work" || exit
  touch models/cup/ref/front.png
  cat > bin/blender <<'STUB'
#!/bin/sh
[ "$1" = --version ] && { echo "Blender 5.0.1"; exit 0; }
[ ! -e fail ] || { echo "NameError: boom"; exit 1; }
printf 'noise\n@triangles\t12\n'
STUB
  chmod +x bin/blender
  PATH="$work/bin:$PATH"
}

@test "start.sh takes the only model, and names its build script when there is one" {
  run sh "$DIR/start.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"models/cup/ref/front.png"*"Write models/cup/build.py"*"render.sh cup"* ]]
  [[ "$output" != *existing* ]]
  touch models/cup/build.py
  run sh "$DIR/start.sh" cup
  [[ "$output" == *"existing"*"models/cup/build.py"* ]]
}

@test "start.sh lists the models when there are several" {
  mkdir -p models/bowl/ref/frames
  run sh "$DIR/start.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"bowl"*"cup"*"Ask the user which"* ]]
}

@test "start.sh fails without a reference" {
  run sh "$DIR/start.sh" plate
  [ "$status" -eq 1 ]
  rm -r models
  run sh "$DIR/start.sh"
  [ "$status" -eq 1 ]
  [[ "$output" == *"has to be made first"* ]]
}

@test "render.sh prints Blender's data lines alone, and names the engine folder in a game repo" {
  touch models/cup/build.py
  run sh "$DIR/render.sh" cup
  [ "$status" -eq 0 ]
  [[ "$output" == "triangles"*"12"*"models/cup/cup.glb"* ]]
  [[ "$output" != *noise* ]] && [[ "$output" != *imports* ]]
  mkdir -p .agents/refs
  printf 'engine_name() { echo Godot; }\nsource_root() { echo game; }\n' > .agents/refs/engine.sh
  run sh "$DIR/render.sh" cup
  [[ "$output" == *"Godot imports into game/Models/cup/"* ]]
}

@test "render.sh fails without build.py, and shows Blender's log when it fails" {
  run sh "$DIR/render.sh" cup
  [ "$status" -eq 1 ]
  touch models/cup/build.py fail
  run sh "$DIR/render.sh" cup
  [ "$status" -eq 1 ]
  [[ "$output" == *"NameError: boom"* ]]
}
