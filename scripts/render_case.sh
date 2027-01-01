#!/usr/bin/env bash
# Renders the case parts to case/render/ and checks that they clear the electronics.
# Needs the board mesh in case/board.stl:
#   kicad-cli pcb export stl --subst-models --user-origin 100x120.6mm -f -o case/board.stl "hardware/Smart USB Relay.kicad_pcb"
# Override the programs with OPENSCAD="...".
set -euo pipefail

cd "$(dirname "$0")/../case"
OPENSCAD="${OPENSCAD:-openscad}"
OUT="render"
mkdir -p "$OUT"
[[ -s board.stl ]] || { echo "case/board.stl is missing, see $0" >&2; exit 1; }

# render SUFFIX MODULE_GAP: both parts and the collision check for one socket height
render() {
  local pids=() part pid log mesh="$OUT/collision$1.stl"
  for part in base lid; do
    $OPENSCAD -q -D "module_gap=$2" -D "part=\"$part\"" -o "$OUT/case-$part$1.stl" case.scad & pids+=($!)
  done
  for pid in "${pids[@]}"; do wait "$pid"; done

  echo "== Collision check, module gap $2 mm"
  rm -f "$mesh"
  if log="$($OPENSCAD -D "module_gap=$2" -D 'part="collision"' -o "$mesh" case.scad 2>&1)"; then
    echo "The case intersects the electronics, see case/$mesh" >&2
    exit 1
  elif ! grep -q "top level object is empty" <<<"$log"; then
    echo "$log" >&2
    exit 1
  fi
}
render "" 7.5
render "-5.7mm-sockets" 8.2

echo "== Images"
view() {
  $OPENSCAD -q --render -D "part=\"$1\"" --imgsize=1400,1050 --viewall --autocenter \
    --camera="0,0,0,$2,0" --colorscheme=Tomorrow -o "$OUT/case-$3.png" case.scad
}
view base 50,0,300 base
view lid 50,0,300 lid
$OPENSCAD -q -D 'part="assembly"' --imgsize=1400,1050 --viewall --autocenter \
  --camera=0,0,0,65,0,310,0 --colorscheme=Tomorrow -o "$OUT/case-assembly.png" case.scad
ls -1 "$OUT"
