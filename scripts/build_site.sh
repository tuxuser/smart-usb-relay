#!/usr/bin/env bash
# Collects the outputs in fab/, kibot/ and case/render/ into _site/ for GitHub Pages.
set -euo pipefail

cd "$(dirname "$0")/.."
OUT="_site"
COMMIT="${GITHUB_SHA:-$(git rev-parse HEAD)}"

rm -rf "$OUT"
mkdir "$OUT"
cp -r fab kibot "$OUT/"
cp -r case/render "$OUT/case"
sed "s/@COMMIT@/$COMMIT/g" site/index.html > "$OUT/index.html"

python3 - "$OUT" <<'EOF'
import pathlib, re, sys, urllib.parse

site = pathlib.Path(sys.argv[1])
links = re.findall(r'(?:href|src)="([^"]+)"', (site / "index.html").read_text())
missing = [l for l in links if "://" not in l and not (site / urllib.parse.unquote(l)).is_file()]
if missing:
    sys.exit(f"Broken links in index.html: {missing}")
EOF
