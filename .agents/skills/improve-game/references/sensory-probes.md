# Multimodal Sensory Probes (`tesisgame`)

Static single screenshots hide animation timing, hit-stop crispness, WebAudio
disconnects, and frame spikes. Store all probe outputs under the gitignored
`build/qa/self-improve/` directory.

## 1. Before/After Motion Contact Sheet (for Game Feel & VFX)

Whenever tuning Jelly merge, collection pop, recoil, ripples, or Boss strikes:
1. Trigger the exact same interaction under a fixed seed (e.g., via Playwright on
   `http://127.0.0.1:41773/` or a windowed Godot render script).
2. Capture a **5–6 frame strip** at fixed offsets around the decisive beat:
   - `t = 0ms` (release / anticipation start)
   - `t = impact` (hit-stop / pure-white or gold flash peak)
   - `t = impact + 50ms` (peak squash / splatter launch)
   - `t = impact + 140ms` (rebound / shock-ring / neighbor cushion pulse)
   - `t = impact + 320ms` (settle / return to readable word rest)
3. Use Python + Pillow (`PIL`) to stitch `Before` (top row) and `After` (bottom row)
   into **one labeled PNG Contact Sheet** with millisecond timestamps on each tile,
   then inspect it via `read_file`.
4. Verify explicitly:
   - Anticipation is snappy without feeling sluggish.
   - Impact flash, splatter, and recoil align cleanly to the same beat.
   - Word spelling, picture art, and level numeral (`1`–`9`) stay readable.
   - Outer `JellyBackdrop` stays positionally calm during normal merges/pops.

## 2. Live WebAudio PCM & Waveform Diagnostic Probe

Godot headless audio tests do NOT catch Web-only Master bus disconnects.
1. **Live Chromium WebAudio Check**:
   - Launch Playwright Chromium against `http://127.0.0.1:41773/` with an `addInitScript`
     hook wrapping `AudioContext` + inserting an `AnalyserNode` before `ctx.destination`.
   - Click `Enter game` and trigger core cues; assert:
     - `AudioContext.state === "running"`
     - Live destination PCM peak `> 0.001` (not silent) and `< 0.98` (no clipping)
     - `console.error === 0` and `pageerror === 0`
2. **Offline Waveform & Onset Chart (when editing/adding WAVs)**:
   - Run `python tools/prepare-jelly-impact-audio.py --check` (or equivalent asset check).
   - Plot waveform envelope + `-40 dBFS` onset latency (`< 8ms` for crisp impacts),
     peak/RMS dBFS, and rapid-fire overlap peak into `build/qa/self-improve/`.
   - Always label subjective acoustic warmth/timbre taste as `[Needs Human Listening]`.

## 3. Repetition & Crowded-Board Performance Probe

- Repeat the changed core action 10–20 times in a row (verifying comfort, zero
  lingering recoil/flash/ripple state, and no console errors).
- Run Godot performance & cache guard suites:
  - `node tools/run-godot.cjs --headless --path . --script tests/godot/word_jelly_tile_performance_tests.gd`
  - `node tools/run-godot.cjs --headless --path . --script tests/godot/word_jelly_drag_performance_tests.gd`
  - `node tools/run-godot.cjs --headless --path . --script tests/godot/word_jelly_interaction_budget_tests.gd`
  - `node tools/run-godot.cjs --headless --path . --script tests/godot/word_jelly_ambient_budget_tests.gd`
  - `node tools/run-godot.cjs --headless --path . --script tests/godot/word_jelly_impact_feel_tests.gd`
