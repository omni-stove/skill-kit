#!/usr/bin/env bats
# analyze.py — each check reports the fault fixture.py plants in the mix, and the reference stays clean.

bats_require_minimum_version 1.5.0

setup_file() {
  export DIR="$BATS_FILE_TMPDIR"
  uv run --quiet --script "$BATS_TEST_DIRNAME/fixture.py" "$DIR"
  uv run --quiet --script "$BATS_TEST_DIRNAME/analyze.py" "$DIR/mix.wav" --ref "$DIR/ref.wav" \
    --kick "$DIR/kick.wav" --bass "$DIR/bass.wav" > "$DIR/out.tsv"
}

# Prints the value in column <col> of the line starting with <label> in section <section>.
value() {
  awk -F'\t' -v s="## $1" -v l="$2" -v c="$3" '$0==s{p=1; next} /^## /{p=0} p && $1==l {print $c; exit}' "$DIR/out.tsv"
}

@test "loudness: the mix's true peak goes over 0 dBTP, the reference's stays under" {
  awk -v v="$(value loudness 'true peak dBTP' 2)" 'BEGIN{exit !(v > 0)}'
  awk -v v="$(value loudness 'true peak dBTP' 3)" 'BEGIN{exit !(v < 0)}'
}

@test "low-end mono: the mix's low end is anti-phase, the reference's is mono" {
  awk -v v="$(value 'low-end mono (<120Hz)' correlation 2)" 'BEGIN{exit !(v < 0)}'
  awk -v v="$(value 'low-end mono (<120Hz)' correlation 3)" 'BEGIN{exit !(v > 0.99)}'
}

@test "stereo phase: the mix loses its low end in mono" {
  awk -v v="$(value 'stereo phase' 'mono loss dB <120Hz' 2)" 'BEGIN{exit !(v < -6)}'
}

@test "band balance: a column compares the mix with the references" {
  [ -n "$(value 'band balance (dB of the file'"'"'s total power)' 'sub 20-60Hz' 4)" ]
}

@test "kick-bass overlap: the 50 Hz band holds both stems" {
  section=$(awk '/^## kick-bass overlap/{print substr($0, 4); exit}' "$DIR/out.tsv")
  awk -v v="$(value "$section" 50 4)" 'BEGIN{exit !(v >= 90)}'
  awk -v v="$(value "$section" 250 4)" 'BEGIN{exit !(v <= 10)}'
}

@test "export accidents: the clip at 10 s and the leading second of silence" {
  [ "$(value 'export accidents (mix)' 'clipped runs (3+ samples at full scale)' 2)" -ge 1 ]
  [[ "$(value 'export accidents (mix)' 'first clips at s' 2)" == 10.00* ]]
  awk -v v="$(value 'export accidents (mix)' 'leading silence s' 2)" 'BEGIN{exit !(v > 0.99 && v < 1.01)}'
}

@test "a lone stem is refused" {
  run --separate-stderr uv run --quiet --script "$BATS_TEST_DIRNAME/analyze.py" "$DIR/mix.wav" --kick "$DIR/kick.wav"
  [ "$status" -eq 1 ]
  [[ "$stderr" == *"--kick and --bass go together"* ]]
}
