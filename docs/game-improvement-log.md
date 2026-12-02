# Game Improvement Log (`tesisgame`)

Persistent experiment ledger for autonomous and human-guided improvement cycles
on Pip's World (`tesisgame`). Read this file at the start of every cycle before
proposing changes.

## Current Baseline
- **Date / Commit**: `2026-12-02` / `30801c73` (production `game-9933447e05c64772.pck.br`)
- **Active Mode & Milestone**: Pending next cycle (select `Short Sprint` or `Long-Horizon /goal` + target Milestone)
- **Fixed Seed / Scenario**: `TBD in next Phase 1 Baseline` (recommend Stage 1, Stage 3 Boss, and Challenge Wave 1 on desktop `1280×800` + mobile `390×844`)
- **QA Evidence Directory**: `build/qa/self-improve/` (gitignored)
- **Core Loop Summary**: Continuous auto-fill `WordJelly` 7×8 board; drag roots/pictures to form Lv1 merged words (displaying level badge `1`), merge identical words into Lv2–Lv9 to unlock chain bursts & bonus coins, collect to clear stage goals and damage the 3D Pirate Boss.
- **Key Baseline Probes**:
  - Web export verified (`400` required audio resources, `0` failures)
  - Chromium WebAudio live check: `AudioContext: running`, `livePeak: 0.076061`, `0` console/page errors
  - Jelly Godot suites & Node asset/web-export tests passing
- **Baseline Bot Stats**: Not yet recorded (build dual-persona `Novice` vs. `Skilled` headless runner on first Core Gameplay Long-Horizon cycle)
- **Top 3 Baseline Weaknesses**:
  1. *TBD during Phase 1 live baseline playtest*
  2. *TBD*
  3. *TBD*

## Human Playtest Feedback (Highest Priority)
<!-- Record human playtest notes after each cycle so next cycles prioritize real player pain points -->
- **2026-11-25 (`f99103dd` → `30801c73`)**
  - **Resolved**:
    - WebAudio total silence after dynamic Music bus creation → fixed via Master bus routing & engine patch (`f99103dd`).
    - High-DPR 9-slice button clipping & map `Claim +100` overlap → replaced with DPR-scaled tactile pills & repositioned banner (`f99103dd`).
    - Weak merge/collect impact feel → upgraded to 0ms A/V-locked Nintendo hit-stop, volume-preserving squash/stretch, glossy color-matched droplets, and 3-layer CC0 foley (`7854ca19`).
    - Dizzying screen shake → replaced multi-cycle board oscillation with critically-damped `<=2.6px` vertical micro-dip on heavy hits, zero-shift backdrop glow pulse on normal hits, and dramatic parallax shockwave reserved for Boss heavy/finisher hits (`989ebf2f`).
    - Confusing Lv1 progression → displayed Lv1 numeral badge `1` on merged jellies and made Lv1 direct-collection-only so Lv2+ clearly unlocks chain bursts (`30801c73`).
  - **Open / Next Focus**:
    - **Product Positioning & Core Selling Points (2026-12-02)**:
      - Target audience is **adults** (NOT a children's / child-friendly app). Eliminate juvenile/kiddie tone wherever encountered.
      - Two North-Star selling points: **爽感 (Visceral Thrill & Chain Payoff — snappy micro-feel + dramatic Lv2–Lv9/Boss chain climax)** and **成就感 (Earned Mastery & Visible Power Growth — high-payoff tactical planning, tangible upgrade/relic power jumps, and weighty conquest ceremony)**.

## Rejected / Reverted Patterns (Do Not Repeat Without New Evidence)
- **Child-friendly / preschool / juvenile framing**: User explicitly directed this is a game for **adults**; do not optimize visuals, copy, pacing, or difficulty for children.
- **Multi-cycle oscillating / horizontal board shake on frequent merges & pops**: caused visible motion sickness (`屏幕的抖动让人有点儿晕`) when repeated; keep normal merges/pops at `0px` board shift and heavy hits strictly single-dip vertical (`<=2.6px`).
- **Moving outer `JellyBackdrop` scenery on ordinary merges/pops**: large peripheral background motion triggers vection/dizziness; limit normal backdrop reaction to pure light/glow pulse and reserve parallax displacement strictly for rare Boss heavy/finisher moments.
- **Dynamic `AudioServer.add_bus()` on single-threaded Godot 4.7.2 Web exports**: triggers Godot Web bus-routing bug that disconnects Master bus 0 from `AudioContext.destination`, causing total silence.
- **Fixed-margin `StyleBoxTexture` 9-slice pills under high DPR**: clips into distorted half-ovals on scaled controls; use DPR-scaled `StyleBoxFlat` or verified DPR-safe styling.
- **Giving Lv1 merged jellies a chain-blast ability (`Little spark`)**: diluted player motivation to merge Lv1+Lv1 into Lv2 and added noisy mini-blasts on every basic pickup.

## Iterations
<!-- Append Iteration 1, 2, 3... entries here during improve-game runs -->
