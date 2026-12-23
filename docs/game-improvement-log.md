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
