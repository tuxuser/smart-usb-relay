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

pids=()
for part in base lid; do
  $OPENSCAD -q -D "part=\"$part\"" -o "$OUT/case-$part.stl" case.scad & pids+=($!)
done
for pid in "${pids[@]}"; do wait "$pid"; done

echo "== Collision check"
rm -f "$OUT/collision.stl"
log="$($OPENSCAD -D 'part="collision"' -o "$OUT/collision.stl" case.scad 2>&1)" && collision=1 || collision=0
if ((collision)); then
  echo "The case intersects the electronics, see case/$OUT/collision.stl" >&2
  exit 1
elif ! grep -q "top level object is empty" <<<"$log"; then
  echo "$log" >&2
  exit 1
fi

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
