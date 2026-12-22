#!/usr/bin/env bash
# Renders the real build to assets/screenshots/*.png (960 by 720) and assets/cover.png (630 by 500, itch.io's
# cover size) with headless Chrome and tools/shot.html. Needs google-chrome.
set -euo pipefail
cd "$(dirname "$0")/.."
tools/build.sh >/dev/null
tmp="$(mktemp -d)"
mkdir "$tmp/web"
trap 'kill $srv 2>/dev/null || true; rm -rf "$tmp"' EXIT
cp -r build/web/. "$tmp/web/"
cp tools/shot.html "$tmp/web/shot.html"
port=8797
python3 -m http.server -d "$tmp/web" $port >/dev/null 2>&1 &
srv=$!
sleep 1
mkdir -p assets/screenshots
shoot() { # scene, size, file
	google-chrome --headless=new --disable-gpu --hide-scrollbars --window-size="$2" --user-data-dir="$tmp/$1" \
		--virtual-time-budget=3000 --screenshot="$PWD/$3" "http://localhost:$port/shot.html?scene=$1" >/dev/null 2>&1
}
jobs=()
shoot title 960,720 assets/screenshots/01-title.png & jobs+=($!)
shoot home 960,720 assets/screenshots/02-home.png & jobs+=($!)
shoot task 960,720 assets/screenshots/03-task.png & jobs+=($!)
wait "${jobs[@]}"
jobs=() # three at a time
shoot lane 960,720 assets/screenshots/04-lane.png & jobs+=($!)
shoot delivery 960,720 assets/screenshots/05-delivery.png & jobs+=($!)
shoot cover 630,500 assets/cover.png & jobs+=($!)
wait "${jobs[@]}"
ls assets assets/screenshots
