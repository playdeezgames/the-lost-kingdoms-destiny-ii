#!/usr/bin/env bash
# Native tests for the town, talking and saves, then a wasm type check of the web layer. (Compiling the tests
# with -o:speed takes four times as long as running them unoptimised.)
set -euo pipefail
cd "$(dirname "$0")/.."
odin test game -define:ODIN_TEST_THREADS=1 -o:minimal
odin check src/web -collection:destiny=. -target:js_wasm32 -vet-shadowing -vet-unused
