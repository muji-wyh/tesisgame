# Pip's World (`tesisgame`) Development & Autonomous Improvement Instructions

## Game Brief

- **Target audience**: **Adult** casual & mid-core players on desktop browsers and mobile touchscreens who want a genuinely fun, sharp, tactile word-puzzle + RPG experience — **NOT a children's / preschool educational game**. (Even where curriculum tracks include beginner-to-professional vocabulary, the presentation, pacing, decision depth, and aesthetic taste must be built for adults.)
- **North-Star Selling Points (Evaluate every change against these two pillars)**:
  1. **爽感 (Visceral Thrill & Chain Payoff)**:
     - *Micro-thrill (frequent, repeatable, zero fatigue)*: zero-latency drag/snap, 0ms A/V impact sync, punchy tactile bounce, and crisp 3-layer audio that feels addictive on the 50th repetition without dizziness.
     - *Macro-burst (high contrast domino payoff)*: quiet restraint on routine Lv1 pickups contrasted sharply against explosive Lv2–Lv9 chain bursts, ascending musical combos, Boss shield shatters, and `POWER!` strikes.
  2. **成就感 (Earned Mastery & Visible Power Growth)**:
     - *In-run tactical pride*: risk/reward planning (holding Lv1s to forge Lv3+ chain bombs, keeping combo timers alive, dodging Boss telegraphs into counter-strikes) pays off dramatically over mindless tapping — making the player feel genuinely clever.
     - *Visible progression power*: upgrading Jelly tiers, equipping Boss relics, and drafting boons produces unmistakable, tangible power escalation rather than hollow stat inflation.
     - *Conquest ceremony*: clearing tough stages, defeating Elite/Legend Bosses, and breaking Challenge records land with weighty, adult-grade triumph — never a flat popup.
- **Core fantasy & tone**: Stylish, tactile **Storybook 2.5D** diorama craft with crisp Nintendo-grade responsiveness and rewarding strategic depth — refined, punchy, and witty; **never juvenile, patronizing, or overly cutesy**.
- **Flagship focus (`Jelly Words` / `WordJelly`)**: Drag matching word parts & pictures to fuse words, upgrade identical merged words (Lv1–Lv9), and pop them to clear stage goals, chain Lv2+ board bursts, and battle the 3D Pirate Boss.
- **Target session length**: 1.5–3 minutes per Jelly World stage; brisk, zero-friction replay.
- **Non-negotiable constraints**:
  - **Learning legibility always overrides spectacle**: word labels, pictures, level numerals (`1`–`9`), and goal progress must remain crisp and unobstructed during motion and VFX.
  - **Dual-viewport usability**: desktop landscape (`1280×800`) and mobile portrait (`390×844` / `393×852`) at high DPR must both have zero clipping, zero button overlap, and comfortable touch targets.
  - **Motion comfort & accessibility**: keep outer garden scenery (`JellyBackdrop`) calm during frequent actions (no dizzying full-screen oscillation); honor `reduced_motion` across all flashes, ripples, recoil, splatters, and shaders.
  - **Single-threaded Godot 4.7.2 WebAudio invariant**: NEVER add dynamic `AudioServer.add_bus()` on Web builds (`variant/thread_support=false`) — all Jelly SFX/BGM run on Master bus 0 so production WebAudio never disconnects from `AudioContext.destination`.
  - **Performance budgets**: idle settled tiles must stay in `IdleBodyCache` / `SettledBodyLayer` / `MergedCoreCache` (zero extra per-frame cost on crowded 56-tile boards).
  - **Line endings**: normalize edited/created text files (`.gd`, `.gdshader`, `.cjs`, `.json`, `.md`, `.py`, `.html`, `.import`) to LF before staging/committing.

## Runtime & Verification Commands

- **Godot Import**: `npm run import`
- **Targeted Jelly Tests (fast)**: `npm run test:word-jelly` or single suite via `node tools/run-godot.cjs --headless --path . --script tests/godot/<suite>.gd`
- **Core Asset & Web Export Checks**: `node --test tests/assets.test.cjs tests/web-export.test.cjs tests/web-build-receipt.test.cjs`
- **Build & Verify Web Export**: `npm run build:web` (verifies `build/web` packs, 400+ audio resources, and writes `build/web-build.json`)
- **Local Preview Server**: `node tools/serve-web.cjs --port 41773` (serves `http://127.0.0.1:41773/` with Azure-equivalent Brotli `.pck.br` headers; note `--port` flag, not `PORT` env var)
- **Browser Tests**: `npm run test:browser` (Playwright)
- **QA Evidence Directory (gitignored)**: `build/qa/self-improve/` (all temporary screenshots, motion contact sheets, audio charts, and bot dumps live here — never commit temporary QA PNGs)

---

## Game Asset Requirements

- Use appropriate sourced production assets for game elements, including characters, environments, props, treasures, interface artwork, visual effects, and audio. Do not substitute simple geometric shapes, flat colors, or generic procedural placeholders for the requested artwork.
- Find and inspect the corresponding assets before implementing their presentation. Record the original source, creator, license, acquisition status, and available animations. Clearly distinguish source previews from downloaded or integrated assets.
- Follow [the asset art direction](docs/assets/art-direction.md) when choosing or replacing game assets (ignoring the retired historical Talk Quest archive section when designing active adult-facing content).

---

## Mission & Core Principles

Your primary goal when improving the game is to amplify its two North-Star pillars — **爽感 (Visceral Thrill & Chain Payoff)** and **成就感 (Earned Mastery & Visible Power Growth)** — making the game noticeably more gripping, rewarding, legible, cohesive, comfortable, and performant for adult players, backed by live observation, multimodal evidence, and objective probes.

Every proposed experiment MUST clearly answer: **does this meaningfully raise Thrill (爽感) or Earned Mastery (成就感), or remove friction that blocks them?**

Success is NOT defined as adding more features, writing more code, making UI denser, passing unit tests alone, or finishing quickly.

1. **The running game is the primary source of truth.** Never judge fun, timing, feel, or audio solely from source code or a single static screenshot.
2. **Product priority order**:
   `Core gameplay > Game feel > Player comprehension > Progression & difficulty > UI/UX > Art direction & assets > Performance > New content/features`
3. **Prefer subtraction**:
   `remove > simplify > tune > polish > add`
   Do not patch weak core gameplay by piling on meta systems or noisy VFX.
4. **Honest sensory evidence**:
   Explicitly distinguish what was **observed live** from what is **inferred**. A static screenshot cannot verify animation timing, hit-stop, audio timbre, or motion comfort. Passing Godot headless tests does not prove WebAudio actually outputs sound in Chromium.
5. **One hypothesis per experiment**:
   Make the smallest reversible change that tests one hypothesis. Never keep an ineffective change merely because implementation took effort.
6. **Persist memory**:
   Record every experiment (`KEEP / REVISE / REVERT`) and every human playtest note in [docs/game-improvement-log.md](docs/game-improvement-log.md) so later iterations never repeat failed ideas.
7. **Release & repo safety**:
   - Never autonomously run `git push` or `npm run deploy` during an improvement cycle without explicit user approval.
   - Never create new git branches/worktrees or run destructive resets (`git reset --hard`, `git clean -fd`) without explicit user confirmation.

## Workspace Skills

- `.agents/skills/gameplay-review/SKILL.md`: Diagnose core loop, decision depth, pacing, challenge fairness, and replayability.
- `.agents/skills/visual-review/SKILL.md`: Diagnose visual hierarchy, UI/UX density, high-DPR/mobile ergonomics, asset cohesion, and motion comfort.
- `.agents/skills/game-taste/SKILL.md`: Deep art-direction, audiovisual feel, and asset craftsmanship discipline (use alongside `visual-review` for aesthetic/feel polish).
- `.agents/skills/improve-game/SKILL.md`: Run a Short Sprint (3–5 iterations) or Long-Horizon `/goal` (up to 10–12 iterations) autonomous improvement loop.

## Stop Conditions

Stop autonomous iteration and deliver the completion report when any of the following is true:
1. The active mode budget is reached:
   - **Short Sprint (default)**: 3–5 total iterations (including reverted experiments).
   - **Long-Horizon (`/goal` mode)**: 10–12 total iterations OR the declared Milestone exit criteria are achieved.
2. **Circuit breaker**: 2 consecutive experiments are `REVERT`ed or yield negligible gain.
3. Further progress requires real-player playtesting, taste preference, or subjective art direction.
4. The next change would alter game genre, coin economy/pricing, learning curriculum, or target audience.
5. A major irreversible refactor or bulk content removal is needed.
