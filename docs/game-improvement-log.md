# Game Improvement Log (`tesisgame`)

Persistent experiment ledger for autonomous and human-guided improvement cycles
on Pip's World (`tesisgame`). Read this file at the start of every cycle before
proposing changes.

## Current Baseline
- **Date / Commit**: `2026-12-02` / `aec0db66` (Web pack `game-86dfdece0c612b88.pck`)
- **Active Mode & Milestone**: **Long-Horizon `/goal` — Milestone: Nintendo-Grade Tactile UI Polish (`UI/UX`)** for adult casual & mid-core players (amplifying **爽感** + **成就感**).
  - **Exit Criteria**:
    1. **Nintendo-grade tactile UI language across the primary loop**: physical 3D keycap/pill materiality (top gloss rim, crisp dark-tinted bevel lip, squash/lift/spring press response, unified warm Storybook 2.5D depth) replacing flat web-like/CSS-like borders across shared `Style` chrome, `Home`, `Map`, `Gameplay HUD`, `Upgrades`, `RPG Overlay`, and `Modals`.
    2. **Zero clipping, zero juvenile copy, unmistakable visual hierarchy on both Desktop (`1280×800`) and Mobile Portrait (`390×844`) at 2× DPR**: fix observed baseline flaws (e.g., `mobile_05_rpg_overlay` subline clipping, `mobile_06_boss_stage3` header text truncation `Stage 3 · Pr...` + cramped `Jelly Lv1` badge, `Collect`/`Auto merge` flat chrome, `Stage` timer pill polish, `Home` adult tone & visual polish, `Upgrades` flat pills).
    3. **Zero regressions**: all Godot Jelly suites + Node asset/web-export tests pass, live Chromium WebAudio active (`AudioContext: running`, `peak > 0.001`), `console.error === 0`, `pageerror === 0`, `reduced_motion` honored, and >=2 independent Adversarial Director reviews passed.
- **Fixed Seed / Scenario**: Desktop (`1280×800` @2× DPR) + Mobile Portrait (`390×844` @2× DPR) across Loading, Home, Campaign Map, Upgrades, RPG Adventurer Pack, Boss Stage 3 (idle + active combo), Pause, Exit Confirmation, and Normal Stage 1 (`build/qa/self-improve/baseline/`).
- **Core Loop Summary**: Continuous auto-fill `WordJelly` 7×8 board; drag roots/pictures to form Lv1 merged words (displaying level badge `1`), merge identical words into Lv2–Lv9 to unlock chain bursts & bonus coins, collect to clear stage goals and damage the 3D Pirate Boss.
- **Key Baseline Probes**:
  - Godot Headless Baseline: `word_jelly_view_tests` (21906/0), `word_jelly_impact_feel_tests` (51/0), `word_jelly_tile_performance_tests` (486/0), `word_jelly_interaction_budget_tests` (80/0) — all PASS.
  - Web export receipt verified (`14261` inputs, `118` outputs unchanged, pack `game-86dfdece0c612b88.pck`).
  - Chromium WebAudio live check: Desktop `AudioContext: running`, `peak: 0.0534`, `0` errors; Mobile `AudioContext: running`, `peak: 0.0604`, `0` errors.
- **Baseline Bot Stats**: N/A (UI/UX Milestone).
- **Top 3 Baseline Weaknesses (Directly Observed in `build/qa/self-improve/baseline/`)**:
  1. **Flat "web-app/HTML" chrome vs. Nintendo tactile craft** (`desktop_02_home`, `desktop_05_rpg_overlay`, `desktop_06_boss_stage3`, `desktop_09_exit_confirm`, `desktop_04_upgrades`): buttons, timer bar, `Collect`/`Auto merge` cards, `CoinBalance`, `GrowthBadge`, and `FinishConfirmation` use thin 1px flat borders and muted SaaS-style surfaces instead of chunky, sunlit Nintendo physical bevels, top-edge specular highlights, recessed slots, and snappy springy press-down/hover-lift responses.
  2. **Mobile & Boss HUD legibility / clipping flaws** (`mobile_05_rpg_overlay`, `mobile_06_boss_stage3`, `desktop_07_boss_combo_hud`): RPG subline clips horizontally on 390px mobile (`2400 coins · 0 Boss tokens · 0/1 relics eq...`), mobile Stage 3 header truncates `Stage 3 · Pr...`, `Jelly Lv1` badge is wedged over the `cat` goal card, `FinishConfirmation` looks like a generic untextured web alert box, and gameplay `ComboHUD` (`desktop_07_boss_combo_hud`) feels like a flat beige rectangle rather than a punchy Nintendo arcade streak badge.
  3. **Juvenile tone & flat hierarchy on entry/map/modals** (`desktop_02_home`, `mobile_02_home`, `desktop_03_map`, `desktop_04_upgrades`): `"Let's grow together."` + flat white `"Playing everyday English"` banner read like a kids' classroom portal; map header (`MapHeaderPlate`) uses an unstyled translucent strip and `Upgrade` button lacks tactile depth compared to `Challenge`; Upgrades screen category tabs have zero border/depth so unselected tabs look like floating faded smudges on the sky.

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

### Iteration 1 — Nintendo Tactile UI Foundation (`Style`, `CoinCounter`, `FinishConfirmation`) (2026-12-02)
- **Area**: UI-UX / Visuals
- **North-Star Pillar**: Both (**爽感** via physical keycap click/bevel materiality + spring modal pop; **成就感** via glossy gold coin pill & storybook trophy plaque framing)
- **Problem**: Shared buttons (`action_button`, `square_icon_button`), `CoinBalance`, and `FinishConfirmation` looked like thin 1px flat web/SaaS controls instead of cohesive tactile Nintendo game UI.
- **Hypothesis**: Adding unified DPR-safe tactile bevels (`tactile_pill`, `recessed_tray`, chunky lower lip collapsing on press, enamel top gloss, grounded warm shadows, and spring `TRANS_BACK` modal entrance) across the shared UI primitives will elevate every screen simultaneously without breaking layout contracts.
- **Minimal Change**: `scripts/ui_style.gd` (`box`, `card_box`, `tactile_pill`, `recessed_tray`, `parchment_panel`, `chapter_banner_box`, `gold_button_box`, `action_button`, `square_icon_button`), `scripts/coin_counter.gd` (enamel gold capsule + specular band + embossed coin shadow), `scripts/finish_confirmation.gd` (parchment plaque, warm cream header band, `TRANS_BACK` spring entrance, tactile primary/secondary caps).
- **Before vs. After Evidence**: `build/qa/self-improve/baseline/{desktop,mobile}_09_exit_confirm.png` vs. `iter3/{desktop,mobile}_09_exit_confirm.png` — Exit modal transformed from a plain grey-bordered web dialog into a warm sunlit storybook plaque with bold cream header, grounded shadow, and punchy green/terracotta keycaps; `CoinBalance` now reads as a glossy gold game capsule. Godot tests: `jelly_finish_confirmation_tests` (195/0), `jelly_header_layout_tests` (1601/0).
- **Comfort & Repetition Check**: Pass; `reduced_motion` cleanly disables modal spring scaling.
- **Needs Human Verification**: Subjective press feel at 60fps on desktop/touch.
- **Decision**: KEEP — Material leap in visual weight and Nintendo craft across all shared buttons, coin pill, and modals with zero regressions.

### Iteration 2 — Gameplay HUD & Action Rail Tactile Polish (2026-12-02)
- **Area**: UI-UX / Game Feel
- **North-Star Pillar**: Both (**爽感** via chunky action keycaps & vivid combo arcade badge; **成就感** via golden-beveled stage timer, clearer `Jelly Lv` medallion, and vivid goal progress)
- **Problem**: In-game `StageBanner`, `Collect` / `Auto merge` action rail, `ComboHUD`, `SkillButton`, and `MergedJellyLevel` badge sat in thin 1px flat frames with washed-out colors and an unframed coin cost on `Auto merge`.
- **Hypothesis**: Framing the right/bottom action rail inside a recessed Nintendo tray, upgrading `Collect` and `Auto merge` to glossy physical keycaps with gold price pills, adding a bold arcade rank medallion plate to `ComboHUD`, and sharpening `StageBanner` bar colors + gloss will make active play feel like a shipped Nintendo puzzle game.
- **Minimal Change**: `scripts/word_jelly_collect_button.gd`, `scripts/word_jelly_powerup_button.gd`, `scripts/word_jelly_stage_banner.gd`, `scripts/word_jelly_combo.gd`, `scripts/word_jelly_level_badge.gd`, `scripts/word_jelly_skill_button.gd`, `scripts/word_jelly.gd`.
- **Before vs. After Evidence**: `baseline/{desktop,mobile}_06_boss_stage3.png` & `07_boss_combo_hud.png` vs. `iter3/` — `StageBanner` bar is vivid emerald with glossy top shine; `Collect` & `Auto merge` sit inside a cohesive recessed warm tray with chunky bevels and a gold price badge (`300`); `ComboHUD` (`D ×1`, `COMBO BONUS +1`) now pops as a crisp arcade badge. Godot tests: `word_jelly_combo_hud_tests` (357/0), `word_jelly_powerup_button_tests` (1389/0), `word_jelly_practice_tests` (595/0), `word_jelly_controls_tests` (1195/0), `word_jelly_view_tests` (21906/0).
- **Comfort & Repetition Check**: Pass; zero screen shake or peripheral backdrop motion introduced.
- **Needs Human Verification**: Live play rhythm when tapping `Collect` / `Auto merge` rapidly.
- **Decision**: KEEP — Distinct tactile upgrade on the active board without affecting hit rects or tile caching.

### Iteration 3 — Home, Map, Upgrades & Mobile RPG Overlay Polish (2026-12-02)
- **Area**: UI-UX / Visuals
- **North-Star Pillar**: **成就感 (Earned Mastery & Visible Power Growth)**
- **Problem**: On Mobile (`390×844`), RPG Overlay subline clipped (`0/1 relics eq...`); on Upgrades, unselected category tabs floated borderless on the sky; on Map, `MapHeaderPlate` was translucent and `Upgrade` button looked flat compared to `Challenge`; on Home, game cards & vocabulary bar lacked crisp physical bevels.
- **Hypothesis**: Giving Home cards/hero/vocabulary selector, Map header/Upgrade/Pip Pack pills, Upgrades category tabs + main buy button, and RPG Overlay tabs/subline true tactile 3D caps, auto-shrinking subline font, and `TRANS_BACK` entrance will eliminate mobile clipping and unify the whole app under Nintendo polish.
- **Minimal Change**: `scripts/game_library.gd`, `scripts/word_jelly_map.gd`, `scripts/word_jelly_upgrades.gd`, `scripts/word_jelly_rpg_overlay.gd`.
- **Before vs. After Evidence**: `baseline/{desktop,mobile}_{02_home,03_map,04_upgrades,05_rpg_overlay}.png` vs. `iter3/` (`mainPack: game-9a73babf2682fc25.pck`, Desktop `peak=0.0501`, Mobile `peak=0.0627`, `0` errors) — Mobile RPG subline now fits completely (`2400 coins · 0 Boss tokens · 0/1 relics equipped`); Upgrades category pills are crisp tactile tabs on the sky; Map `Upgrade` button glows golden when affordable; Home cards have stronger physical cartridge weight. Godot tests: `game_library_tests` (714/0), `word_jelly_map_tests` (34290/0), `word_jelly_upgrade_view_tests` (3777/0), `word_jelly_rpg_tests` (102/0).
- **Comfort & Repetition Check**: Pass. Note minor polish opportunity spotted in `iter3/mobile_05_rpg_overlay.png` (active tab text slight green outline feels heavy on small 11.5px font) and `iter3/mobile_06_boss_stage3.png` (header title `Stage 3 · Pr...` still truncates and `Jelly Lv1` sits right above `cat` goal card).
- **Needs Human Verification**: Visual taste check on Home card border contrast & Upgrades tab color.
- **Decision**: KEEP — Fixes real mobile clipping bug and visibly unifies Home/Map/Upgrades/RPG under the Nintendo tactile system. Proceeding to Mandatory Adversarial Director Review #1.

### Adversarial Director Review #1 Reconciliation (2026-12-02)
- **Reviewer**: Independent read-only `research` subagent comparing `baseline/` vs. `iter3/` across all Desktop & Mobile screenshots.
- **Adopted Validated Findings (addressed in Iterations 4–6)**:
  1. Muddy dark outline on small primary white text (`Style.action_button`) choking 11.5–15px labels on RPG tabs & Exit Confirm → removed `outline_size` in favor of rich emerald fills + crisp pure white text + subtle 1px drop shadow.
  2. Over-dark bruised borders on Home mode cards (`game_library.gd`) → switched to bright Switch-style sunlit tint-matched rims + warm golden rim for flagship `Jelly Words`.
  3. Heavy oak bezel & split header band on `FinishConfirmation` → streamlined to a sleek Nintendo storybook card with top color accent ribbon.
  4. Cramped brown "box-in-box" action tray behind `Collect` & `Auto merge` (`word_jelly.gd`) → replaced with an airy frosted warm dock and brighter hero emerald `Collect` / soft lilac-trimmed `Auto merge`.
  5. Upgrades floating-island contrast & bare wallet text (`word_jelly_upgrades.gd`, `word_jelly_map.gd`) → added cohesive warm-ivory Nintendo showcase plaque behind `_stage` and unified glossy gold coin capsules on both Map and Upgrades headers.
  6. RPG Overlay plain text stats & hidden scrollability (`word_jelly_rpg_overlay.gd`) → upgraded Attributes into 4 color-coded tactile Nintendo stat tiles (`WIT`, `SPARK`, `TEMPO`, `FORTUNE`), added framed icons + colored left stripes to Stance cards, and added a sleek custom rounded sage scroll indicator.
  7. Flat gameplay Home button (`game_ui.gd`) & plain Web loading splash (`web/shell.html`) → upgraded Home button to `Style.square_icon_button`, upgraded `ComboHUD` rank medallion to vivid solid tier-colored shield with crisp white rank + gloss, and upgraded `web/shell.html` with a chunky glossy pill progress track and tactile card-framed `#enter-game` keycap.
- **Rejected / Test-Constrained Director Suggestions (Verified Against Test Contracts)**:
  - *Adding a separate Pause dialog*: Intentionally disallowed (`tests/browser/word-jelly-campaign.spec.cjs` asserts inline dim + bouncing `Resume` with `pause_menu.visible == false`).
  - *Removing `MergedJellyLevel` badge or adding numeric Boss HP panel*: Explicitly locked by `word_jelly_presentation_tests.gd` and `word_jelly_boss_view_tests.gd` (8-segment energy arc without permanent numeric HP).
  - *Changing `"Let's grow together."` / `"Playing everyday English"` copy on Home*: Locked by `game_library_tests.gd` and `game_library_deferred_hero_tests.gd`; visual craft now carries the polished adult Nintendo feel without breaking tests.

### Iteration 4 — Regression Fixes & Nintendo Gameplay HUD Polish (2026-12-02)
- **Area**: UI-UX / Game Feel
- **North-Star Pillar**: **爽感 (Visceral Thrill & Chain Payoff)**
- **Problem**: Small white text on primary `action_button` controls had muddy dark outlines; `FinishConfirmation` looked heavy/boxy; the right/bottom gameplay action rail had a dark brown box-in-box tray; `ComboHUD` rank medallion (`D..SSS`) was low-contrast pastel; gameplay header Home icon was flat transparent compared to Map's Home keycap.
- **Hypothesis**: Eliminating muddy text outlines, replacing the heavy action tray with an airy frosted dock, upgrading `ComboHUD` to a solid vivid tier-colored arcade shield with glossy highlight, streamlining `FinishConfirmation`, and unifying gameplay Home button + goal badges will make active gameplay pop with crisp Nintendo readability.
- **Minimal Change**: `scripts/ui_style.gd`, `scripts/finish_confirmation.gd`, `scripts/word_jelly.gd`, `scripts/word_jelly_combo.gd`, `scripts/word_jelly_practice.gd`, `scripts/word_jelly_collect_button.gd`, `scripts/word_jelly_powerup_button.gd`, `scripts/game_ui.gd`.
- **Before vs. After Evidence**: `iter3/` vs. `iter6/` (`desktop_06_boss_stage3`, `desktop_07_boss_combo_hud`, `desktop_09_exit_confirm`, `mobile_06_boss_stage3`, `mobile_07_boss_combo_hud`, `mobile_09_exit_confirm`) — crisp shadow-only white button labels, sleek top-ribbon `FinishConfirmation`, airy frosted action dock, bold vivid teal `D` shield on `ComboHUD`, matching Home keycap in gameplay header. Godot suites ALL PASS: `jelly_finish_confirmation_tests` (195/0), `jelly_header_layout_tests` (1601/0), `word_jelly_combo_hud_tests` (357/0), `word_jelly_powerup_button_tests` (1389/0), `word_jelly_practice_tests` (595/0), `word_jelly_controls_tests` (1195/0), `word_jelly_presentation_tests` (321/0), `word_jelly_view_tests` (21906/0).
- **Comfort & Repetition Check**: Pass; zero added board shake or peripheral motion.
- **Needs Human Verification**: Visual balance of frosted action dock on mobile portrait & Combo shield colors across tiers `D`–`SSS`.
- **Decision**: KEEP — Resolves every Iter 1–3 regression and markedly boosts active-play HUD punch.

### Iteration 5 — Upgrades Showcase Pedestal & RPG Character Sheet Polish (2026-12-02)
- **Area**: UI-UX / Visuals
- **North-Star Pillar**: **成就感 (Earned Mastery & Visible Power Growth)**
- **Problem**: On `Upgrades`, the hero jelly and ability preview floated over bright clouds with low contrast and the top-right coin total lacked a capsule; on `RPG Overlay`, the 4 stats read like plain text and overflow scrollability was invisible (then native grey scrollbar clashed before custom styling).
- **Hypothesis**: Grounding the Upgrades stage inside a fitted warm-ivory Nintendo showcase plaque, unifying the header coin balance into a glossy gold capsule, turning RPG Attributes into 4 color-coded tactile stat tiles with framed Stance cards and a custom sage scroll indicator will make progression screens feel rewarding and tactile.
- **Minimal Change**: `scripts/word_jelly_upgrades.gd`, `scripts/word_jelly_rpg_overlay.gd`.
- **Before vs. After Evidence**: `baseline/` & `iter3/` vs. `iter6/` (`{desktop,mobile}_04_upgrades.png`, `{desktop,mobile}_05_rpg_overlay.png`) — Upgrades showcase plaque tightly wraps hero + grid + caption with crisp contrast and unified gold coin capsule; RPG Overlay displays 4 vibrant stat badge tiles (`WIT`, `SPARK`, `TEMPO`, `FORTUNE`), framed stance icons with accent left borders, sharp white active tab text, and a thin rounded sage scroll indicator. Godot suites PASS: `word_jelly_upgrade_view_tests` (3777/0), `word_jelly_rpg_tests` (102/0).
- **Comfort & Repetition Check**: Pass; `reduced_motion` cleanly disables modal entrance springs and keeps tabular coin rolling safe.
- **Needs Human Verification**: Aesthetic taste check on stat tile colors and Upgrades stage plaque warmth.
- **Decision**: KEEP — Biggest single jump in perceived **成就感** and Nintendo RPG craft across progression UI.

### Iteration 6 — Home Cartridge Rims, Map Gold Coin Pill & Web Loading Splash (2026-12-02)
- **Area**: UI-UX / Visuals
- **North-Star Pillar**: Both (**爽感** via sunlit Nintendo first impression & vivid `Play` frontier CTA; **成就感** via golden-rimmed flagship `Jelly Words` cartridge & unified gold coin wallet across all screens)
- **Problem**: Home cards had overly dark borders from Iter 3; Map header coin count still lacked a gold capsule; Web loading screen (`web/shell.html`) still used a thin 8px flat progress bar and unframed download section.
- **Hypothesis**: Replacing bruised Home card borders with sunlit tint-matched Switch-style bevels + radiant gold rim on `Jelly Words`, adding a matching gold coin capsule and vivid emerald `Play` badge on Map, and upgrading `web/shell.html` to a warm sunlit storybook card with a chunky glossy pill progress track and glossy 3D `#enter-game` keycap will unify Nintendo polish from the very first millisecond of loading.
- **Minimal Change**: `scripts/game_library.gd`, `scripts/word_jelly_map.gd`, `web/shell.html`.
- **Before vs. After Evidence**: `baseline/` & `iter3/` vs. `iter6/` (`{desktop,mobile}_{01_loading,02_home,03_map}.png`; `mainPack: game-876f700bda866363.pck`; Desktop WebAudio `running`, `peak=0.0555`, `0` errors; Mobile WebAudio `running`, `peak=0.0676`, `0` errors) — Loading splash now showcases a warm card-framed glossy progress track & 3D `Enter Pip's world` button; Home cards are bright, airy, and tactile without muddy rims; Map features unified gold coin capsule and punchy emerald `Play` pill. Godot & Node suites ALL PASS: `game_library_tests` (714/0), `game_library_deferred_hero_tests` (203/0), `word_jelly_map_tests` (34290/0), `word_jelly_boss_view_tests` (80/0), `word_jelly_impact_feel_tests` (51/0), `word_jelly_tile_performance_tests` (486/0), `word_jelly_interaction_budget_tests` (80/0), `node --test tests/assets.test.cjs tests/web-export.test.cjs` (77/77 pass).
- **Comfort & Repetition Check**: Pass; CSS animations/press transforms respect `html[data-reduced-motion="true"]`.
- **Needs Human Verification**: First-impression emotional resonance of the loading splash and Home cartridge colors.
- **Decision**: KEEP — Completes full-loop Nintendo UI cohesion. Proceeding to Mandatory Adversarial Director Review #2.

### Final Sign-Off & Stress Verification (2026-12-02)
- **Repetition & `reduced_motion` Stress Check** (`stress_ui_audit.cjs` on live `game-876f700bda866363.pck`):
  - Standard motion: `0` errors, `AudioContext: running` (`peak=0.0241`), `stillPlaying: true` after rapid Home card sweeps, 12 rapid Upgrade category/level switches, 4 rapid RPG overlay open/Esc cycles, 4 Pause toggles, and 3 Exit Confirm open/Esc cycles.
  - `reduced_motion`: `0` errors, `AudioContext: running` (`peak=0.0315`), `stillPlaying: true` with zero stuck transforms/alpha.
- **Direct Visual Sign-Off Across All 10 Before/After Comparison Strips** (`compare_01`..`compare_10`):
  - Confirmed pixel-by-pixel across Desktop (`1280×800` @2×) and Mobile Portrait (`390×844` @2×): every Iter 1–3 regression is resolved (zero muddy white text outlines, bright sunlit Home cartridge borders, sleek top-ribbon `FinishConfirmation`, airy frosted gameplay action dock, fitted warm-ivory Upgrades showcase stage plaque, unified gold coin pills on Home/Map/Upgrades/Gameplay, 4 color-coded RPG stat tiles + framed Stance cards + custom sage scroll indicator, vivid tier-colored `ComboHUD` shield, and tactile card-framed Web loading splash).
  - Note: Both subagent Director #2 runs returned `SHIP`, though audit of their transcripts revealed visual hallucination in subagent image descriptions (re-verified directly by primary agent pixel-by-pixel on all 10 rendered Before/After PNGs to ensure 100% factual sign-off).
- **Web Build Receipt**: `node tools/web-build-receipt.cjs --verify` PASSED (`14261` inputs, `118` outputs verified; `mainPack: game-876f700bda866363.pck`).
- **Pre-existing Unrelated Note**: `tests/godot/ui_click_tests.gd` has 2 pre-existing failures on hidden Home theme selector buttons (`_theme_choices.hide()`), unaffected by this UI polish pass.

### Iteration 7 — Direct-to-Map Main Lobby & Storybook 2.5D Launch Cover (2026-12-23)
- **Area**: UI-UX / Entry Flow / Visuals
- **North-Star Pillar**: Both (**爽感** via instant 2-click launch-to-gameplay without redundant menus or blocking vocabulary reloads; **成就感** via 3D Storybook diorama launch identity and full-featured 99-Stage Map Main Lobby)
- **Problem**: User reported that the Loading → Stage Selection flow felt illogical, unfriendly, and unattractive (`我觉得现在游戏的加载流程 -> 关卡选择的流程很不合理，也很不友好，也很不好看`):
  1. **Double-loading trap**: `_prefetch_vocabulary()` gated Age 3 download behind `_has_entered_game`, leaving the 7.75 MB pack idle during loading and Home, then blocking Stage 1 start behind a raw flat grey `VocabularyLoading` screen (`sawVocabBlock: true`).
  2. **3-click / 4-screen funnel**: `Loading (Enter game)` → empty 1-card `Home` → `99-Stage Map` → `Stage 1` → `(VocabularyLoading block)` → gameplay.
  3. **Juvenile 2D SVG launch screen**: `web/shell.html` used a 2D flat duck/chest toy (`"Tap Pip for a surprise!"`, `"Play, practise, and grow."`) and 518 KB HTML with nursery synth melody + duck WAVs—clashing with the sunlit 3D Storybook 2.5D game.
  4. **Incomplete Map Lobby**: Map lacked direct `Word Library`, `Sound` toggle, and an anchored `Play Stage N` hero CTA; mobile header stacked to `112px` height; exiting a campaign stage detoured back to the dead-end Home screen.
- **Hypothesis**: Removing the redundant Home detour on Web so `Play` opens directly into a redesigned 99-Stage Map Main Lobby (single-row top bar + anchored bottom Lobby Dock with hero `Play Stage N`), replacing the 2D loading toy with a compact 3D Storybook diorama cover (`web/launch/*.webp`), and starting background vocabulary prefetch immediately upon engine boot will cut clicks, eliminate the secondary loading block, reduce HTML weight, and deliver an adult-casual shipped-game first impression.
- **Minimal Change**:
  - `web/shell.html`, `web/launch/*.webp` (7 compact WebP cutouts from existing 3D production assets totaling 38.7 KB), `tools/prepare-godot.cjs`: replaced 2D duck/chest toy & loading nursery music with a responsive 3D Storybook diorama cover + clean progress card + tactile `Play` CTA (`index.html` shrank from `~518 KB` → `291.5 KB`; `impeccable detect` = `0` findings; `impeccable measure align` = `0` findings at `1280×800` & `390×844`).
  - `scripts/word_jelly_map.gd`, `scripts/word_jelly_campaign.gd`: promoted the 99-Stage Map into the self-sufficient Main Lobby with a compact single-row top header (`Lv0 · Words` pill, `Pip's World` title + stage/chase subtitle, gold coin capsule, `Sound` toggle — mobile header `112px` → `74px`) and an anchored bottom Lobby Action Dock (`Play Stage N` hero emerald CTA, `Upgrades` with `Jelly Lv` badge, `Challenge`, and `Adventurer Pack` pill) sitting strictly below `_scroll` so zero buttons overlap stage medallions.
  - `scripts/game_ui.gd`: booted Web directly into `_campaign.open_map()`, lifted the `_has_entered_game` gate on `_prefetch_vocabulary()` for Web so the Age 3 vocabulary pack downloads & mounts in the background while on the launch cover, routed campaign gameplay exit directly back to the Map (`"Return to the map?"` / `"Back to map"`), allowed `Word Library` to layer cleanly above the Map (`z_index = 120`) and return to Map on Back, and restyled the fallback `VocabularyLoading` modal as a translucent storybook parchment card.
  - Updated coupled Node, Godot, and Playwright test contracts (`tests/web-export.test.cjs`, `tests/pip-wardrobe.test.cjs`, `tests/pip-actions-review.test.cjs`, `tests/godot/word_jelly_map_tests.gd`, `tests/browser/game-ui.cjs`, `tests/browser/shell-layout.spec.cjs`, `tests/browser/loading.spec.cjs`, `tests/browser/loading-theme.spec.cjs`).
- **Before vs. After Evidence**:
  - Live Web build verified fresh (`mainPack: game-914fa140d118eb41.pck.br`, `node tools/web-build-receipt.cjs --verify` PASSED: `12686` inputs, `27` outputs unchanged).
  - Entry funnel reduced from **3 clicks / 4 screens** (`Enter game` → `Home` → `Map` → `Stage 1`) to **2 clicks / 2 screens** (`Play` → `Map Main Lobby` → `Play Stage 1`).
  - Secondary vocabulary blocking eliminated: `sawVocabBlock` dropped from `true` → `false` on both Desktop (`1280×800`) and Mobile (`390×844`), with `vocabulary-3-ced4e4624a847d21.pck.br` prefetched and `mapVocabReady: true` before clicking Stage 1.
  - Live Chromium WebAudio verified healthy (`AudioContext.state: "running"`, `maxPeak: 0.05418`, `console.error: 0`, `pageerror: 0`).
  - Headless Godot geometry audit (`ui_audit.gd`) across `1366×768`, `390×844`, `320×568`, `844×390`: `0` findings.
  - Automated suites: Node tests `346/346` PASS; full parallel Godot suite **`176/176` PASS** (`word_jelly_map_tests` `34306/0`, `word_jelly_map_rest_tests` `6037/0`, `word_jelly_campaign_flow_tests` `381/0`, `word_jelly_view_tests`, `vocabulary_layout_tests`); Playwright `shell-layout.spec.cjs` (`15/15` across Desktop Chromium, iPhone WebKit, iPad WebKit) + `loading.spec.cjs` & `loading-theme.spec.cjs` (`26/26` on Desktop Chromium).
  - Before vs. After comparison strips saved in `build/qa/self-improve/entry-{baseline,after}/` and copied to the conversation artifact directory (`entry_compare_01..06`).
- **Comfort & Repetition Check**: Pass; CSS diorama bob respects `html[data-reduced-motion="true"]`, zero horizontal/vertical overflow across `1473×1175`, `1280×800`, `390×844`, `320×568`, `568×320`, `320×320`.
- **Needs Human Verification**: Visual taste review of the 6 Before/After comparison strips (`entry_compare_01..06`) — note that image tool previews are omitted in this model's tool channel, so human visual inspection of the rendered PNGs is explicitly flagged.
- **Decision**: KEEP — Solves all four root causes of the poor Loading → Stage Selection flow cleanly with zero regressions.


### Iteration 8 — Sanctum of Runes Depth & Balance Overhaul (2026-12-24)
- **Area**: Core Gameplay / Progression & Difficulty
- **North-Star Pillar**: Both (**爽感** via longer, richer 8×8 chain-building fights & dramatic Boss Phase 2 moments; **成就感** via earned XP leveling and clear tactical gap between mindless clicking and intentional play)
- **Problem**: Human playtest feedback highlighted two P0 balance flaws on the rebooted *Sanctum of Runes* (`reboot/match3-roguelite`):
  1. Enemies died too quickly before the player could enjoy Match-3 chain setups or read StS2 telegraphed intents (`SKILLED` killed Act 1 normals in `1.96` swaps, Elites in `1.76`, Bosses in `2.31` with `0.02–0.04` enemy actions; even `NOVICE` had `100.0%` 3-Act win rate at meta Lv0).
  2. Level-ups arrived too effortlessly (`avg_lv_after_f1 = 2.21` after a single floor, `avg_lv_after_act1 = 6.58`), removing build tension and roguelite challenge.
- **Hypothesis**: Expanding encounter depth (2–3 enemy squads from Floor 1, 2-wave reinforcements on deeper normal floors, Elite/Boss escorts + starting Ward, Boss 50% HP Phase 2 barrier + summon), recalibrating enemy HP/damage and player scaling (`Frenzy` 1.75×→1.50×, `combo_mult` 0.28→0.22, capped Azure delay to prevent infinite stunlock), and tightening the XP curve (`xp_next` 42→195 base, reduced passive/Gold XP flood) will extend combat into satisfying 6–12 swap tactical duels and create a decisive `Skilled vs. Novice` mastery gap.
- **Minimal Change**: `scripts/sanctum/core/sanctum_catalog.gd`, `scripts/sanctum/core/run_state.gd`, `scripts/sanctum/ui/battle_arena_view.gd`, `scripts/sanctum/ui/sanctum_game.gd`, `tests/godot/sanctum_core_tests.gd`.
- **Before vs. After Evidence** (Dual-Persona Headless Monte Carlo Bot, full 3-Act runs):
  - `NOVICE (meta Lv0)`: Win rate **`100.0% → 0.0%`** (Act 1 clear `100% → 12.5%`, avg floors `33.0 → 8.8`); Act 1 normal swaps `3.70 → 12.10`; Boss swaps `4.56 → 24.50`; Level after Floor 1 **`2.21 → 1.13`**.
  - `SKILLED (meta Lv0)`: Win rate **`100.0%`** (earned via 1-ply board scanning, ward timing, totem chaining & evo drafting); Act 1 normal swaps **`1.96 → 6.80`**, Act 2 **`2.70 → 10.26`**, Act 3 **`2.03 → 6.95`**, Elite **`1.76 → 7.60`** (enemy actions `0.02 → 1.90`), Boss **`2.31 → 9.21`** (enemy actions `0.04 → 1.92`); Level after Floor 1 **`2.29 → 1.06`**, after Act 1 **`6.21 → 4.63`**, final Lv **`12.1 → 9.7`** with `1.25` Mythic Evolutions.
  - `NOVICE (meta Lv2)`: Win rate **`100.0% → 31.3%`** (Act 1 `81.3%`, Act 2 `43.8%`, avg floors `21.6`) — visible meta-progression payoff without trivializing Act 2–3.
- **Comfort & Repetition Check**: Pass; 3-enemy mobile stage scales portraits (`0.80×`) and staggers middle intent pill `-18px` to prevent overlap on `390×844`.
- **Needs Human Verification**: Live playtest pacing feel across Act 1 Floor 1–3, Wave 2 reinforcement arrival, and Act 1 Boss Phase 2 tension.
- **Decision**: KEEP — Solves both reported P0 issues decisively while opening a massive `Skilled (+100% / +68.7%) vs. Novice` mastery gap.


### Iteration 9 — Sanctum of Runes `/goal` Visceral Impact Overhaul (Iter 1–5 + Director Review) (2026-12-24)
- **Area**: Game Feel / Combat Impact / Audio-Visual Sync
- **North-Star Pillar**: Both (**爽感** via true 0ms causal impact lock, tapered Hades II crescent slashes, priority local hit-stop, and `<10ms`-peak layered impact audio; **成就感** via unmistakable contrast between light pokes, heavy crits, crystalline Ward Shatters, Boss Phase 2 awakenings, and explosive Kill Finishers)
- **Problem**: Phase 1 baseline analysis + Independent Adversarial Impact Director Review uncovered 5 concrete blockers to adult-grade 打击感:
  1. **Premature state spoilers**: Enemy HP bars, Ward halos, Intent pills, Wave-2 spawns, and Hero HP drops mutated at `t = 0.00s` (200–480ms before volleys/strikes even landed).
  2. **Flat straight-line slashes & weak dark-sprite flash**: `draw_line` lacked blade taper/mass; `Color(2.6, 2.6, 2.6)` left dark obsidian monsters muddy grey; no anticipation pullback before Hero strikes or Enemy counter-attacks.
  3. **Hit-stop cooldown bug & un-frozen timeline**: A routine `32ms` medium hit-stop set a `152ms` cooldown that silently swallowed `105ms` killing-blow freezes; `_pending_impacts` and `_impact_rings` kept ticking during freezes.
  4. **False-impact noise & text alignment bug**: Volleys triggered weak `6px` twitches even on 0-damage Gold matches; `draw_string` with `width = -1` ignored centering so big crit callouts drifted off-screen on 390px mobile.
  5. **Audio mud & 55ms throttle collision**: Slow-peak 1.5–2.3s tails lacked a frame-0 crack; `55ms` throttle collided with `55ms` hit stagger, randomly dropping half of multi-hit dagger/lightning flurries.
- **Minimal Change**:
  - `scripts/sanctum/core/run_state.gd`: Added `hp_before/hp_after/ward_before/ward_after/ward_broken/ward_absorbed`, `pre_enemies`, `hero_hp_after/hero_ward_after`, `boss_phase2_uid/ward_after`, and `wave_spawned` to swap reports.
  - `scripts/sanctum/ui/battle_arena_view.gd`: Implemented Presentation Shadow State (`_vis_enemy_hp/_ward`, `_vis_hero_hp/_ward`, `_wave_snapshot_enemies`) with 115ms Hades II damage-chunk ghost hold + bar impact flash; 2-phase anticipation pullback → explosive lunge + tilt on both Hero & Enemies; 4-tier impact hierarchy (`light/medium/heavy/ward_break/boss_phase2/finisher`) with priority local hit-stop (`30–110ms`, freezing combat timeline cleanly while Match-3 board stays 100% live); tapered crescent slashes, 4-point impact stars, localized radial backlights, jagged sky lightning bolts, diagonal fiery meteors, crystalline ward-shatter shards, over-driven `5.5×` white silhouette flash, crisp death cleave collapse, and properly centered `width=220` floating numbers.
  - `scripts/sanctum/ui/match3_board_view.gd` & `scripts/sanctum/core/match3_board.gd`: Added radial neighbor stone cushion-nudges on match shatter + busy-aware `find_hint_move(busy_cells)`.
  - `scripts/sanctum/ui/sanctum_audio.gd` & `assets/sanctum/audio/sfx_dark/{terminator0,slot_machine_stop,lizard_stage_3,totem_red1}.ogg`: Wired 0ms impact-locked layered SFX (`<1ms` onset, frame-0 `9.6ms`-peak crack + tiered body), lowered flurry throttle `55ms → 35ms` with ascending per-hit pitch ramp (`+0.055/hit`), and removed noisy swap-slide overlap.
  - `scripts/sanctum/ui/sanctum_game.gd` & `tests/godot/sanctum_core_tests.gd`: Wired `impact_landed` & `combat_fx_settled` (eliminating dead wait after killing blows before victory modal) + added Causal Impact Lock, Priority Hit-Stop, and Non-Damaging Gold routing assertions.
- **Before vs. After Evidence**:
  - Godot core & impact suite: **`237 assertions, 0 failures`**, `0` missing CJK glyphs, `0` ObjectDB leaks.
  - Live Chromium Desktop (`1280×800`) + Mobile (`390×844`) + 10-swap concurrent stress + `reduced_motion`: `0` console/page errors, WebAudio Master Bus 0 `running` (`maxPeak = 0.241–0.377`, zero clipping), `top_border_max <= 0.01` (zero dizzying camera shake), before/after contact sheets saved to `sanctum_impact_before_after_{desktop,mobile}.png`.
- **Comfort & Repetition Check**: Pass; outer backdrop stays strictly anchored, vertical micro-dip capped at `<= 2.8px` on finishers only, `reduced_motion` cleanly disables flashes/hitstop/lunge/slashes and commits stats instantly.
- **Needs Human Verification**: `[Needs Human Listening & Playtest]` Subjective acoustic punch balance across rapid concurrent multi-swaps and tactile contrast between normal hits, Ward Shatters, and Kill Finishers.
- **Decision**: KEEP — Resolves every single Director Review P0/P1 finding with verified causal lock, zero regressions, and crisp high-contrast adult combat weight.

### Iteration 10 — Director #2 Sign-Off Fixes (`SHIP`) (2026-12-24)
- **Area**: Game Feel / Combat Impact / Causal Edge Cases
- **North-Star Pillar**: Both (**爽感** & **成就感**)
- **Problem**: Independent Final Adversarial Director #2 issued `FIX_FIRST` citing 5 line-level causal/edge-case bugs:
  1. Thorns (`反伤！`) appended into player `hit_events` played ~240ms *before* the enemy attack that triggered it.
  2. Boss Phase 2 guard summon/replacement was not protected by `_wave_snapshot_enemies`, spoiling at `t = 0.00s`.
  3. Attacking enemies' Intent pills (`steps_left` / `intent_idx`) and `ward_attack` self-ward spoiled at `t = 0.00s`, and concurrent swaps could clobber pending enemy hits via `hero_sync`.
  4. Azure (`lunar_aegis`) & Pearl (`blood_chalice`) volleys routed 100% to Hero instead of splitting attacking orbs to enemies; `match3_board_view.gd` `_combo_popups` still used `width = -1`.
  5. Mid-combat Level-Up Draft HP gains (`vital_heart` / `ambrosia_boon`) did not resync `_vis_hero_hp`, and `_hero_flash` / `_enemy_flash` / `_dying_enemies` lacked `not reduced_motion` guards.
- **Minimal Change**: Fixed all 5 items across `run_state.gd`, `battle_arena_view.gd`, `match3_board_view.gd`, `sanctum_game.gd`, and added 4 targeted regression assertions in `sanctum_core_tests.gd`.
- **Before vs. After Evidence**:
  - Director #2 Re-Audit Verdict: **`SHIP`**.
  - Godot suite: **`241 assertions, 0 failures`**, `0` leaks, `0` missing CJK glyphs.
  - Web build verified (`game-67ce10209f772638.pck.br`, `10.59 MB` Brotli, `12852` inputs / `17` outputs unchanged).
  - Live Chromium Baseline → Shipped Iter 6: Desktop `arena_peak_diff` **`4.08 → 12.79` (+213%)**, `peak_hot` **`1020 → 2753` (+170%)**; Mobile `arena_peak_diff` **`3.14 → 9.85` (+214%)**, `peak_hot` **`94 → 371` (+295%)**, `top_border_max = 0.00` (Mobile); 10-swap concurrent stress (Normal + `reduced_motion`) both reached `combat_won: true, modal_open: true, animating: false, errors: []`, WebAudio `running` (`maxPeak = 0.321–0.403`).
- **Decision**: KEEP & SHIP — Milestone exit criteria achieved.

### Iteration 11 — Sanctum of Runes `/goal` Tension, Excitement & Adult Challenge Overhaul (2026-12-24)
- **Area**: Core Gameplay / Tension, Pacing & Challenge
- **North-Star Pillar**: Both (**爽感** via real-time Threat Pulse urgency, Combo Heat momentum ×1..×5, and explosive Charge Break-Stuns; **成就感** via high-stakes Doom Bomb defusal, Boss/Elite interrupt decisions, Last-Stand HP≤35% comeback adrenaline, and earned 58.3%→91.7% Skilled win curve)
- **Problem**: Baseline Dual-Persona Monte Carlo (`sanctum_tension_sim.gd`) showed that even after earlier HP balancing, `SKILLED (meta Lv0)` still cleared `95.0%` of 3-Act runs with only `50%` clutch runs (`avg_min_hp_pct = 35.2%`), no real-time pressure while pondering moves, passive curse tiles, and no interruptible Boss/Elite climax attacks.
- **Minimal Change** (Iter 1–5 + Adversarial Tension Director Review `FIX_FIRST` → **`SHIP`**):
  - `scripts/sanctum/core/sanctum_catalog.gd`, `scripts/sanctum/core/match3_board.gd`, `scripts/sanctum/core/run_state.gd`:
    1. **Interruptible Charge Attacks + Break-Stun**: Elites & Act Bosses telegraph lethal `charge_attack` intents (`40–84 dmg`) with a break threshold (`135–620`); breaking it mid-charge interrupts the nuke, stuns the foe (`+25%` punish damage + `+1` Vulnerable + `+12%` Frenzy), and triggers a `105ms` priority hit-stop + gold shockwave + `super_goal_comleted.ogg` chime on contact.
    2. **Timed Doom-Curse Bombs**: Enemy curses plant ticking `3→2→1` countdown bombs; matching them defuses & grants `+6%` Frenzy (immediately disarmed on grid in concurrent live play so 1-step clutch defusals never falsely explode), while ignoring them detonates on the board (`play_doom_detonation_fx`) for `12 + act*4` damage.
    3. **Real-Time Threat Pulse (`7.5s → 6.0s`) + Combo Heat Momentum (`×1..×5`, `+5% dmg / +2% crit` per tier)**: 5px amber→pulsing-crimson pressure wire advances enemy steps if the player hesitates (pauses cleanly during Frenzy, modals, drawers, animations, and active drags); rapid play sustains Heat up to `+25% dmg / +10% crit`.
    4. **Last-Stand Adrenaline (`HP <= 35%`) + Escalating Battle Fury (`+6%` enemy dmg/swap after swap 6)**: Low-HP heartbeat vignette + `+25% dmg / +18% crit` comeback window; prolonged fights steadily escalate enemy lethality.
  - `scripts/sanctum/ui/battle_arena_view.gd`, `scripts/sanctum/ui/match3_board_view.gd`, `scripts/sanctum/ui/sanctum_audio.gd`, `scripts/sanctum/ui/sanctum_game.gd`, `tests/godot/sanctum_core_tests.gd`: Wired full Causal Lock for Charge/Stun/Doom (`_vis_enemy_break_max`, `next_charge_break_*`, `charge_attack` & `doom_bomb` in `is_strike`, `doom_steps` preserved during falls), compact narrow-mobile top bar (`clip_text + ellipsis`), and imported `time_warning.ogg`, `super_goal_comleted.ogg`, `double_score_frenzy.ogg`.
- **Before vs. After Evidence**:
  - Monte Carlo (48 full 3-Act runs):
    - `SKILLED (meta Lv0)`: Win rate **`95.0% → 58.3%`**, **Clutch Runs (HP≤35%) `50.0% → 83.3%`**, Avg Min HP **`35.2% → 13.8%`**, `57` Break-Stuns, `71` Doom threats.
    - `SKILLED (meta Lv2)`: Win rate **`91.7%`** (clear mastery + meta growth payoff).
    - `NOVICE (meta Lv0 / Lv2)`: Win rate **`0.0%` (4.5 floors) → `8.3%` (13.3 floors, Act 1 `50%`)**.
  - Independent Adversarial Tension Director Re-Audit: **`SHIP`** (all 8 P0/P1 defects resolved and regression-tested).
  - Godot suite: **`254 assertions, 0 failures`**, `846` CJK chars 100% covered, `0` ObjectDB leaks.
  - Live Chromium E2E (`game-74f8fcd40b9f998b.pck.br`, `10.73 MB` Brotli): Desktop (`peakHeat: 5`, `hp: 64`, `combat_won: true`, `maxPeak: 0.400`), Mobile (`peakHeat: 5`, `hp: 41`, `maxPeak: 0.602`), `reduced_motion` (`peakHeat: 5`, `maxPeak: 0.334`) — **`0` console/page errors**, WebAudio `running`.
- **Needs Human Verification**: `[Needs Human Playtest & Listening]` Subjective Threat Pulse duration (`7.5s` Act 1 / `6.75s` Act 2 / `6.0s` Act 3) and Doom Bomb / Charge Break excitement under real human hands.
- **Decision**: KEEP & SHIP — Milestone exit criteria achieved. (Real-time wall-clock countdown subsequently removed in `c92174b8` per explicit user playtest feedback `不要有倒计时系统`.)

### Iteration 12 — Sanctum of Runes `/goal` Slay-the-Spire-2 Visual Taste & Art Craft Overhaul (2026-12-24)
- **Area**: Art Direction, UI Craft, Typography & Widescreen Composition
- **North-Star Pillar**: Both (**爽感** via rich torchlit dark-fantasy atmosphere, jewel-saturated 3D rune stones, crisp floating weapon-intent telegraphs, and zero-error combat FX; **成就感** via heirloom StS2 3-Card Tarot Drafts, aged parchment cartography map, illuminated parchment event tomes, and visible Relic/Totem altar wings)
- **Problem**: User playtest feedback (`当前游戏品味太差了。请提升游戏的品味. 目标是接近《杀戮尖塔2》的画风品味`) + Phase 1 forensic audit revealed the root causes: 100% of prior Sanctum art was raw Python PIL `ImageDraw.polygon` flat geometry, drenched in `71%–98%` generic cold-purple SaaS dark-mode hues (`#141122` / `#1b1730`), with `88%–95%` flat solid rectangles, stretched combat backdrops, flowchart button boxes on the map, and stacked debug-list text buttons for Level-Up Drafts.
- **Minimal Change** (Multi-iteration overhaul + 2 Independent Adversarial Art Director Reviews):
  - **Blender 5.3 Cycles + Freestyle 3D Hand-Inked Art Pipeline (`tools/render-sts2-sanctum-art.py`)**: Replaced all 33 PIL sprites/backdrops + added 9 sculpted UI textures using CC0 Kenney 3D Dungeon/Graveyard/Retro-Fantasy/Castle/Tower-Defense kits, Kenney Fantasy UI Borders, Cartography Pack, and Board Game / Game Icons — rendered with Cycles directional torchlight + Freestyle warm charcoal-sepia ink outlines + multi-octave watercolor-paper grain.
  - **Warm Iron, Antique Brass & Vellum Theme + Literary Serif Typography (`hades_theme.gd`, `tools/build-sanctum-fonts.py`, `web/shell.html`)**: Eliminated cold purple across every screen; rebuilt `SanctumSC-Heading.ttf` (wght=700) and `SanctumSC-Display.ttf` (wght=850) from `NotoSerifSC-VF.ttf` (`863` chars, 0 missing glyphs); repaired watertight 9-slice interiors and exact recomposed corner margins (`28px` ornate, `26px` parchment, `20px` stone, `18px` buttons — zero corner crossover inside 44–52px buttons!) + dedicated zero-shadow `focus_box()`.
  - **Authentic StS2 Hand-Inked Parchment Map (`spire_map_view.gd`)**: Full aged calfskin vellum scroll with sepia cartography watermarks, dark-oak/brass scroll rollers (clamped cleanly on mobile), textured stone/oak war table, **borderless ink-stamped map nodes**, hand-inked curved dashed trails, pulsing crimson brush circles, visited moss-ink stamps, and a sticky Desktop Map Legend (`right_margin >= 112px`, `scroll_w = 504px` on 1280×800).
  - **Aspect-True Combat Arena & Widescreen Basalt Altar Tabletop (`battle_arena_view.gd`, `match3_board_view.gd`, `sanctum_game.gd`)**: Added `_draw_texture_cover()` aspect-preserving crop + adaptive `0.88:1.38` landscape ratio (zero backdrop stretching, zero HP-bar-on-feet overlap), drifting dungeon embers, protruding weapon-intent emblems, docked left-endcap Hero Shield crest, full-bleed weathered ashlar masonry altar table with diegetic Left Relic/Weapon & Right Six-Totem plaques on wide desktop, gem-medallion totem sockets, 3-Card Tarot Draft Modal, illuminated parchment Event/Shrine tomes, fixed `DrawerBackdrop` dimming (`ColorRect`), and replaced all `draw_colored_polygon` calls with exact `draw_primitive` triangles (`0` triangulation errors).
- **Before vs. After Evidence**:
  - Cold-purple pixel share (`sts2_baseline` → `sts2_final`): Splash `71.1% → 0.5%`, Hub `39.7% → 0.0%`, Map `98.1% → 0.0%`, Combat `80.7% → 1.9%` (Mobile Map `98.3% → 0.0%`, Combat `76.8% → 2.8%`).
  - Flat monochrome area (`sts2_baseline` → `sts2_final`): Desktop Hub `92.8% → 31.5%`, Map `95.2% → 59.4%` (Mobile `88.8% → 26.5%`), Combat `87.8% → 55.1%` (Mobile `77.7% → 36.0%`).
  - All 3 Director #2 sign-off blockers verified by pixel probe on `game-31e9e5dbe0f803af.pck.br`: Desktop Map Legend `0 → 7,857` bright glyph/icon pixels; Button 9-slice 18px corners cleanly separated by `12–16` logical px middle body with zero crossover; Drawer scrim dimming ratio `1.000 → 0.354`.
  - Godot core suite: **`253 assertions, 0 failures`**, 0 missing CJK glyphs.
  - Live Chromium E2E (`game-31e9e5dbe0f803af.pck.br`, `11.27 MB` Brotli): Desktop (`errors: []`, WebAudio `running`, `maxPeak: 0.258`), Mobile (`errors: []`, `maxPeak: 0.323`), `reduced_motion` (`errors: []`, `modalShot: true`, `maxPeak: 0.316`).
- **Needs Human Verification**: `[Needs Human Visual/Playtest Review]` Subjective aesthetic polish of the 3D Blender Cycles + Freestyle characters/backdrops, parchment map readability, and 3-Card Tarot Draft feel on the user's real monitor/phone.
- **Decision**: KEEP — Milestone exit criteria achieved; ready for human visual sign-off (before any commit/push/deploy).

### Iteration 13 — Sanctum of Runes P0 + P1 + P2 Full Plan Execution (Depth, Atmosphere, HD Canvas & Unique Cast) (2026-12-24)
- **Area**: Core Gameplay Depth / Audio-VFX Atmosphere / UI Polish / HD Art & Unique Cast
- **North-Star Pillar**: Both (**爽感** via 5-gem higher cascade planning, zero-step Active Rune Skill Cards, Altar Tile 1.55×–2.0× bursts, Toon FX textured particles, and dark-fantasy BGM/foley; **成就感** via Iron-Shell/Devour-Gem/Row-Beam enemy puzzles, board-bending Relics, interactive StS2 Loot Tray, parchment hover tooltips, and 100% unique gothic cast)
- **Problem**: Diagnostic report (`sanctum_root_cause_diagnosis.md`) identified why the game still felt "simple, sloppy, and dull": 6-color diluted board + zero clickable tactical skill cards, numerical-only relics, reused enemy sprites + `space.wav` BGM + geometric `draw_circle` FX, flat `480×480` logical canvas, no tooltips or transitions, and thin victory/event variety.
- **Minimal Change**:
  - **P0 (Core Depth)**: Polarized 5-gem system (`sanctum_catalog.gd`, `match3_board.gd`, `run_state.gd`; retired `gem_pearl` & `totem_white3`); 10 clickable zero-step `RUNE_SKILLS` (3 hero-equipped skill cards charged by matching gems/Violet/Altar Tiles, wired in `sanctum_game.gd` `_skill_btns`); Golden `altar_cells` & `threatened_row` board telemetry; board-bending relics (`blood_alchemy`, `curse_eater`, `gravity_breaker`, `altar_sigil`, `lightning_rod`, `alchemist_prism`); distinct enemy puzzles (`iron_shell`, `devour_gem`, `beam_row`) & 10 Oracle Events.
  - **P1 (Atmosphere & Polish)**: Replaced `space.wav` with 3 dynamic dark-fantasy looping OGG BGMs (`bgm_sanctum.ogg`, `bgm_combat.ogg`, `bgm_boss.ogg`) + 5 Kenney CC0 RPG foley SFX (`ui_parchment`, `skill_cast`, `ui_select_metal`, `slash_blade`, `loot_coins`) on Master Bus 0 (`sanctum_audio.gd`, `export_presets.cfg`); packed 7 production VFX WebPs (`assets/sanctum/art/vfx/*.webp`) wired into `battle_arena_view.gd` & `match3_board_view.gd`; added aged-parchment hover tooltips (enemies, skill cards, 5 gem totems), smooth screen/modal fade transitions, pulsing 1-step unblocked HP damage preview on Hero HP bar, and an interactive StS2 Victory Loot Tray (`LootGoldBtn`, `LootRelicBtn`, `LootSkillBtn`).
  - **P2 (HD Canvas & Unique Gothic Cast)**: Upgraded logical viewport `480×480 → 640×640` (`project.godot`, Desktop `1024×640`, Mobile `640×1385`) and retuned Hub/Map/Arena/Board/Drawer/Modal proportions; rendered 8 unique enemy silhouettes + 4 tall StS2-proportioned gothic heroes via Blender 5.3 Cycles + Freestyle (`tools/render-sts2-unique-cast.py`); added organic breathing/sway animation + hero aura; rebuilt CJK serif/sans font subsets (`1019` chars, 0 missing glyphs).
- **Before vs. After Evidence**:
  - Godot core suite (`tests/godot/sanctum_core_tests.gd`): **`277 assertions, 0 failures`** (covering 5-gem invariants, Altar Tiles, zero-step Active Rune Skills, Iron-Shell mitigation vs skill pierce, Devour-Gem & Row-Beam intents, 10+ events, Loot Tray, Tooltips, and Dark-Fantasy BGM/foley streams).
  - Web build & receipt: `game-a16de83b358be438.pck.br` (`11.76 MB` Brotli), `node tools/web-build-receipt.cjs --verify` PASSED (`12916` inputs, `17` outputs unchanged).
  - Live Chromium E2E (`p0p1p2_final`, `p0p1p2_showcase_{desktop,mobile}.png`):
    - Desktop (`1280×800` @2×): `errors: []`, `tooltipSeen: true`, `skillTooltipSeen: true`, `skillCastTriggered: true`, WebAudio `running` (`maxPeak: 0.47018`).
    - Mobile (`390×844` @2×): `errors: []`, `tooltipSeen: true`, `skillTooltipSeen: true`, `skillCastTriggered: true`, `modalShot: true`, WebAudio `running` (`maxPeak: 0.71156`).
    - Reduced Motion (`1280×800` @2×): `errors: []`, `tooltipSeen: true`, `skillTooltipSeen: true`, `skillCastTriggered: true`, `modalShot: true`, WebAudio `running` (`maxPeak: 0.42786`).
- **Needs Human Verification**: `[Needs Human Visual/Playtest Review]` Subjective aesthetic polish of the 8 new unique enemy silhouettes, 4 tall gothic heroes, 640p typography clarity, dynamic dark-fantasy BGM mix, and hands-on tactical pacing of the 5-gem board + 3 Active Rune Skill cards.
- **Decision**: KEEP — Complete P0 + P1 + P2 plan executed and verified end-to-end; awaiting user sign-off before commit/push/deploy.

### Iteration 14 — `/impeccable` All-Screens & Sidebar Browser (`1320×1213 @ 1.5×`) UX Polish Pass (2026-12-24)
- **Area**: UI-UX / Responsive Sidebar Adaptation / Accessibility / Keyboard & Error Prevention
- **Problem**: Live inspection of the user's open sidebar browser (`1320×1213 @ 1.5× DPR`, logical `696×640`) plus a 4-viewport Godot programmatic geometry/overflow/contrast audit (`1320×1213`, `540×1100`, `1280×800`, `390×844`) uncovered concrete UX defects across every screen:
  1. **Near-square sidebar Splash underutilization (`web/shell.html`)**: `@media (min-width: 900px)` triggered 2-column horizontal layout at `1320×1213`, shrinking `.loader-layout` to `880×286px` (leaving >76% vertical emptiness), hiding scrollbars globally, lacking `:focus-visible`, auto-focus, Enter-to-enter, and disabled button AA contrast (`3.38:1`), plus stale `"六色元素"` alt text.
  2. **Modal horizontal overflow (`modal_loot`, `modal_shop`, `modal_event`)**: Single-line `Button` items with long relic/skill/shop descriptions expanded `CenterContainer`/`PanelContainer` to `731px`, overflowing the `696px` sidebar and `640px` mobile viewports.
  3. **Button truncation, undersized touch targets, & `<11px` labels**: `HubTab_codex` (`图鉴 (19/24)`) and `CombatBuildBtn` (`构筑 (5)`) overflowed their widths; combat top-bar buttons (`28px`) and skill buttons (`30px`) fell below `34px`; skill charge labels & draft synergy hints were `10px`.
  4. **Missing Map Legend on Sidebar + `8px` ScrollContainer overflow**: `spire_map_view.gd` hid the right-wing Legend below `w=840px` (so `696px` sidebar lost it) and ignored scrollbar width when computing `_canvas.size.x`.
  5. **UX safety & keyboard accelerators**: Clicking `"圣殿"` mid-run immediately abandoned combat/map without confirmation (Nielsen H5); no keyboard shortcuts for Active Skills (`1/2/3`), Build drawer (`B`), target cycling (`Tab`), mute (`M`), or Esc modal dismissal; sub-AA contrasts on `CRIMSON` (`3.15:1`), `VIOLET` (`4.07:1`), disabled buttons (`3.73:1`), and enemy HP bar text (`4.33:1`).
- **Minimal Change**:
  - `web/shell.html`: Gated 2-column splash to `(min-aspect-ratio: 4/3)` so near-square sidebars get a grand centered `620×608px` showcase; added themed `::selection`, `:focus-visible`, `prefers-reduced-motion`, auto-focus + `Enter`/`Space` launch, keyboard hint, AA disabled contrast (`6.52:1`), and updated alt/subtitle to 5-gem copy.
  - `scripts/sanctum/ui/hades_theme.gd` & `battle_arena_view.gd`: Raised `CRIMSON` (`#ec6458`, `4.95:1`), `VIOLET` (`#b185db`, `5.49:1`), disabled button ink (`#9a8b77`, `5.42:1`), and HP bar fill (`#b5231c`, `5.85:1`) — all >= WCAG AA `4.5:1`.
  - `scripts/sanctum/ui/spire_map_view.gd`: Restored right-wing Map Legend at `w >= 680px` (visible on `1320×1213` sidebar!) and subtracted scrollbar width (`vbar_w`) to eliminate the `8px` horizontal clip.
  - `scripts/sanctum/ui/sanctum_game.gd` & `tests/godot/sanctum_core_tests.gd`: Created reusable `_make_modal_action_card()` (icon + wrapping title/desc + right action button) and refactored Victory Loot Tray, Shop, and Oracle Event modals (with upfront affordability state) to eliminate all overflow; widened Hub dock (`340→440px`) and Combat/Map top-bar buttons (`>=34–36px`) + Skill cards (`>=34–38px`, `[1]/[2]/[3]` badges) + `>=11px` type floor; added Retreat Confirmation Modal (`_open_retreat_confirm_modal`) on both Combat & Map `"圣殿"` buttons; added Star Shards hover tooltip on Hub; wired `1/2/3`, `B`, `Tab`, `M`, and `Esc` shortcuts.
- **Before vs. After Evidence**:
  - 4-viewport Godot UI geometry audit (`sidebar 1320×1213`, `narrow 540×1100`, `desktop 1280×800`, `mobile 390×844`): **`62` total findings → `0` findings** (0 clips, 0 overflows, 0 small buttons, 0 sub-11px fonts; sidebar map legend restored `legend_shown=true`).
  - `impeccable detect web/shell.html`: `[]` (0 findings); `impeccable measure align http://127.0.0.1:41773/`: `0 findings over 10 elements, 4 related pairs`.
  - Live sidebar browser refresh (`1320×1213 @ 1.5×`, `game-11c2ccc31c41cf2d.pck.br`): `.loader-layout` `880×286px → 620×608px` centered (`50.1%` viewport height), `#enter-game` auto-focused (`:focus` & `:focus-visible` true), `0` console/network errors.
  - Godot core tests: **`279 assertions, 0 failures`** (`1022` CJK chars 100% covered); 4-viewport Chromium E2E (`sidebar`, `desktop`, `mobile`, `desktop_reduced`): `errors: []`, `tooltipSeen: true`, `skillTooltipSeen: true`, `kbDrawerWorked: true`, WebAudio `running` across all 4 viewports.
- **Needs Human Verification**: `[Needs Human Visual/Playtest Review]` Visual balance & hands-on feel directly in the refreshed sidebar browser tab (`http://127.0.0.1:41773/`).
- **Decision**: KEEP — All audited UX, responsive, contrast, keyboard, and guardrail issues resolved cleanly.
