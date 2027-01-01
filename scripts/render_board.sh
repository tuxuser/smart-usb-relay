#!/usr/bin/env bash
# Renders the board images in docs/. Needs KiCad 10 with its 3D models and Python module,
# as in the kicad/kicad:10.0.9-full image.
set -euo pipefail

cd "$(dirname "$0")/.."
PCB="hardware/Smart USB Relay.kicad_pcb"
# Beside the board, so that the project's relative model paths resolve
STACKED="hardware/stacked-$$.kicad_pcb"
MODULE="$(mktemp --suffix=.wrl)"
trap 'rm -f "$STACKED" "${STACKED%.kicad_pcb}.kicad_pr"* "$MODULE"' EXIT

python3 scripts/add_supermini_model.py "$PCB" "$STACKED" "$MODULE"

rm -f docs/pcb-*.png
render() {
  kicad-cli pcb render -w 1600 -h 1200 -o "$@" >/dev/null
}
# kicad-cli takes an angle that starts with a minus sign only in quotes
pids=()
render docs/pcb-top.png --side top "$PCB" & pids+=($!)
render docs/pcb-bottom.png --side bottom "$PCB" & pids+=($!)
render docs/pcb-3d.png --zoom 0.85 --rotate "'-50,0,35'" "$PCB" & pids+=($!)
render docs/pcb-stacked.png --zoom 0.85 --rotate "'-50,0,35'" "$STACKED" & pids+=($!)
for pid in "${pids[@]}"; do wait "$pid"; done
# kicad-cli exits with 0 on a usage error
ls -1 docs/pcb-{top,bottom,3d,stacked}.png
