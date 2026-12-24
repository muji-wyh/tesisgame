# Sanctum of Runes (`符文圣殿`) Development Instructions

## Project Overview

- **Game**: *Sanctum of Runes* (`符文圣殿`) — Godot 4.7.2 (GL Compatibility, single-threaded Web export) dark-fantasy Match-3 × Roguelite combining *Treasures of Montezuma* concurrent free-swap + refill gating, *Slay the Spire 2* branching parchment map & tactical enemy intents, and *Vampire Survivors* level-up boon drafting & Mythic Super-Weapon evolutions.
- **Target audience**: Adult casual and mid-core players on desktop browsers (`1280×800`+) and mobile touchscreens (`390×844`).

## Hard Invariants

1. **Single-threaded WebAudio**: Keep all SFX/BGM players on Master Bus 0 (`AudioServer.bus_count == 1`). Never call `AudioServer.add_bus()` on Web builds (`variant/thread_support=false`).
2. **Explicit Web Export File List (`export_presets.cfg`)**: The Web preset uses `export_filter="resources"`. Every new `.gd` script MUST be added to `export_files` in `export_presets.cfg` and `SCRIPTS` in `scripts/web_bootstrap.gd`, or the exported `.pck.br` will fail at runtime.
3. **CJK Font Subset Coverage**: Whenever new Chinese characters are added to `scripts/sanctum/**/*.gd` or `web/shell.html`, run `npm run fonts:build` (`python tools/build-sanctum-fonts.py`) and `npm run import` before testing. `sanctum_core_tests.gd` enforces 0 missing glyphs.
4. **Animated Board Gravity (`defer_board_refill`)**: In live UI combat, board-clearing effects (Totems, Relics, Active Skills, Enemy Intents) must leave cleared cells empty (respecting active `busy_cells`) so `Match3BoardView` animates every gravity fall from above instead of popping gems in place.
5. **Line Endings**: Normalize modified text files (`.gd`, `.cfg`, `.cjs`, `.json`, `.md`, `.py`, `.html`) to LF (`\n`).
6. **Release Safety**: Never commit, push, deploy, create branches/worktrees, or run destructive git commands without explicit user confirmation.

## Commands

- **Import & Run All Tests**: `npm test` (runs `tests/godot/sanctum_core_tests.gd` + Node infra tests)
- **Fast Godot Core Suite**: `npm run test:core`
- **Rebuild CJK Fonts**: `npm run fonts:build`
- **Build & Verify Web Export**: `npm run build:web` (writes & verifies `build/web-build.json`)
- **Local Preview Server**: `node tools/serve-web.cjs --port 41773` (serves `http://127.0.0.1:41773/` with Azure-equivalent Brotli `.pck.br` headers)
- **Deploy to Azure**: `npm run deploy` (or `powershell -NoProfile -ExecutionPolicy Bypass -File tools\deploy-web.ps1 -SkipBuild`)
