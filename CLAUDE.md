# CLAUDE.md

## Project

**The Lost Kingdom's Destiny II** is TheGrumpyGameDev's 2023 text adventure (Visual Basic, prose by ChatGPT), ported to Odin / `js_wasm32` on December 22, 2026. The original repo `playdeezgames/the-lost-kingdoms-destiny` is **private and stays private** (the author's choice): do not copy its source, history or notes here. `QUIRKS.md` lists what was kept and what changed.

## Layout

- `game/` (package `game`, no JS): `game.odin` (town, talking, menus; `choose` fills a `View`), `text.odin` (all the prose), `save.odin`. `game_test.odin` is `#+build !js`.
- `src/web/main.odin` (`#+build js`): hands the view to the page, takes choices, stores the game in progress and the slots. Imports `destiny:game` through `-collection:destiny=.`.
- `web/index.html`: real text and buttons (no canvas), keyboard, `localStorage` (`the-lost-kingdoms-destiny-ii:current`, `:slot1` to `:slot5`), footer credits and back links, and a hidden LootLocker feedback link (`LL_KEY` empty: no LootLocker game yet, the author's call). `__BUILD__` is stamped by `tools/build.sh`.

## Commands

```bash
tools/test.sh               # native tests, wasm type check
tools/build.sh [--size]     # build/web
tools/make_shots.sh         # screenshots and cover from the real build (headless Chrome + tools/shot.html)
tools/pages.sh              # shipping build to docs/ for GitHub Pages; never commits or pushes
tools/ship.sh [--push]      # test, size build, zip; pushes to itch ONLY with --push. shippit.sh wraps it
```

## Rules (from the vault, `/home/yermom/git/bok-of-splorr/splorr`, `Home.md` first; note `Games/The Lost Kingdom's Destiny II.md`)

- Never `git push` or ship unless the user says so ("push" is `git push`; "ship" is itch.io). One ship a day through Coxswain (`ship_today` first).
- Do not rewrite the prose, and do not describe the clichés or the unfinished story as a problem: the clichés are the point, and the page says it is partly finished.
- ChatGPT's part (text) and Claude's (code) stay credited on the page and in the itch copy.
- Changing the town, a speech's place in `Speech` or a saved field: raise `SAVE_VERSION`.
