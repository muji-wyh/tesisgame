---
name: improve-game
description: >-
  Runs an autonomous observe-hypothesize-experiment-playtest-decide improvement
  loop on Pip's World (tesisgame) using real Godot/Web builds, browser evidence,
  multimodal sensory probes, headless playtest simulation, and a persistent log.
  Supports Short Sprints (3–5 iterations) and Long-Horizon /goal milestone runs.
---

# Improve Game (`tesisgame` Autonomous Iteration Loop)

Read `AGENTS.md` and `docs/game-improvement-log.md` first.
Activate `gameplay-review`, `visual-review`, and `game-taste` as needed.

## Mode Selection (Short Sprint vs. Long-Horizon `/goal`)

Determine and log the active mode at the start of the cycle:
- **Short Sprint (default)**: 3–5 total iterations (including `REVERT`ed experiments).
- **Long-Horizon (`/goal` mode)**: Activated when the user invokes `/goal` or explicitly
  requests a deep multi-hour/overnight milestone run.
  - Lock onto **ONE Milestone** (e.g., `Core Gameplay`, `Game Feel`, `UI/UX`, or `Art Cohesion`)
    with 2–3 concrete exit criteria before editing anything.
  - Cap at **10–12 total iterations** (including `REVERT`s).
  - Trigger **Mandatory Adversarial Director Review** every 3 iterations and before completion.
  - **Circuit Breaker**: if **2 consecutive iterations** are `REVERT`ed or yield negligible gain,
    stop immediately and escalate to the user rather than thrashing.

## Hard Rules (`tesisgame`-Specific)

- **Never modify code before establishing a live baseline** (Phase 1).
- **P0 Gate**: While an unresolved `P0` core gameplay issue exists, do NOT spend
  iteration budget on pure art or VFX polish (unless the user explicitly scoped the
  session to visuals/feel only).
- **One primary hypothesis per iteration** so causality stays clean.
- **No fake verification**:
  - Logic/view/perf edits must pass relevant Godot headless suites (`node tools/run-godot.cjs --headless --path . --script tests/godot/<suite>.gd` or `npm run test:word-jelly`).
  - Any browser verification MUST rebuild (`npm run build:web`) and confirm the served `mainPack` fingerprint in `build/web/index.html` updated (never test stale packs).
  - Any audio/Web edit MUST verify real Chromium WebAudio output (`AudioContext.state === "running"` and non-zero destination PCM peak on Master bus; NEVER add `AudioServer.add_bus()` on Web).
  - Note known pre-existing caveats: `voice_pop_model_tests.gd` has a pre-existing unrelated failure; `voice_pop_rewards_visual_review.gd` requires a real display driver (not `--headless`).
- **Exact Per-Iteration Checkpoint & Safe Revert**:
  - Before editing, save a lightweight pre-experiment snapshot/patch of only the files
    to be edited (e.g., under `build/qa/self-improve/checkpoints/iter-N/`) so `REVERT`
    restores **only this iteration** without touching earlier `KEEP`s or pre-existing work.
  - **Never** run `git reset --hard`, `git clean -fd`, `git push`, `npm run deploy`,
    or create new git branches/worktrees without explicit user permission.
- **Evidence Hygiene**: save all screenshots, contact sheets, audio charts, and bot
  dumps inside `build/qa/self-improve/` (gitignored) or the conversation artifact directory.
- **Single Preview Server Hygiene**: run ONE `node tools/serve-web.cjs --port 41773`
  daemon during the cycle and kill it cleanly in Phase 7.
- **LF Line Endings**: normalize modified text files to LF (`.gd`, `.gdshader`, `.cjs`, `.json`, `.md`, `.py`, `.html`, `.import`).

---

## Phase 1 — Parallel Multi-Angle Baseline (Read-Only)

Do NOT edit game code during Phase 1.

1. Read `docs/game-improvement-log.md`:
   - Treat unresolved entries under `Human Playtest Feedback` as top-priority inputs.
   - Respect `Rejected / Reverted Patterns` so failed ideas are not repeated without new evidence.
2. Ensure `build/web` is fresh (`node tools/web-build-receipt.cjs --verify` or `npm run build:web`)
   and start the single preview server: `node tools/serve-web.cjs --port 41773`.
3. **Fan out baseline observation in parallel**:
   - **Live Browser & Visual Track**: open `http://127.0.0.1:41773/` via the `browser`
     subagent or Playwright; play through at least one full core loop; capture desktop
     (`1280×800`) + mobile portrait (`390×844`) baseline screenshots in `build/qa/self-improve/baseline/`.
   - **Sensory, Audio & Performance Track**: read [references/sensory-probes.md](./references/sensory-probes.md);
     record console/page errors (`must be 0`), `mainPack` hash, live Chromium WebAudio
     `AudioContext` state + destination PCM peak, and baseline motion contact sheet if targeting feel.
   - **Headless Godot & Bot Track (Long-Horizon or Core Gameplay runs)**: run key Jelly
     suites (`word_jelly_impact_feel_tests.gd`, `word_jelly_view_tests.gd`, `word_jelly_tile_performance_tests.gd`,
     `word_jelly_interaction_budget_tests.gd`); if targeting core loop/difficulty/pacing,
     read [references/playtest-bot.md](./references/playtest-bot.md) and capture baseline
     `Novice` vs. `Skilled` 50-run headless stats.
4. Synthesize one concise **Baseline Assessment** and, in Long-Horizon mode, declare the
   **Milestone Goal & Exit Criteria** in `docs/game-improvement-log.md`.

---

## Phase 2 — Diagnose & Select ONE Experiment

1. Identify at most **3 highest-impact problems** respecting `AGENTS.md` priority order
   (`Core gameplay > Game feel > Comprehension > Progression > UI/UX > Art > Performance`).
2. Before proposing additions, ask: *"Would removing or simplifying something solve this better?"*
3. Pick **ONE** problem and define:
   - `North-Star Pillar`: **爽感 (Thrill)** / **成就感 (Earned Mastery)** / Both (and why)
   - `Problem` & `Root Cause`
   - `Hypothesis` (why adult players will feel a concrete jump in thrill or mastery)
   - `Minimal Experiment` (smallest coherent reversible change)
   - `Verification Plan` (exact before/after comparison on the same fixed seed/scenario + probes)

---

## Phase 3 — Implement Minimal Experiment

- Save the pre-experiment checkpoint of the target files under `build/qa/self-improve/checkpoints/`.
- Implement only what is needed to test the hypothesis cleanly.
- Preserve `reduced_motion`, tile `Control` hit rectangles, `IdleBodyCache` / `SettledBodyLayer`
  invariants, and `tests/assets.test.cjs` / `tests/web-export.test.cjs` contracts.

---

## Phase 4 — Real Playtest & Multimodal Before/After Comparison

1. Run targeted Godot headless tests + Node checks (`tests/assets.test.cjs`, `tests/web-export.test.cjs`
   when assets/packaging changed).
2. Rebuild Web export (`npm run build:web`) and confirm the served `mainPack` hash updated.
3. Replay the **exact same scenario / fixed seed** and compare against the **previous
   `KEEP` checkpoint** using the matching modality (see [references/sensory-probes.md](./references/sensory-probes.md)):
   - **UI / Visual**: desktop (`1280×800`) + mobile portrait (`390×844`) side-by-side screenshots.
   - **Motion / Game Feel**: generate and visually inspect a **Before vs. After Motion Contact Sheet**
     (labeled 5–6 frame strip across anticipation → hit-stop → squash → rebound → settle).
   - **Audio**: run the Chromium WebAudio PCM probe + offline waveform/onset chart (`< 8ms` attack,
     no silence/clipping) and mark subjective timbre balance as `[Needs Human Listening]`.
   - **Core Gameplay / Difficulty / Pacing**: re-run the **Dual-Persona Headless Bot** (50–100 seeds)
     and compare clear rate, fail reasons, dead-state rate, and `Skilled - Novice` gap.
4. Run the **Repetition Stress Check**: repeat the changed core action 10–20 times in a
   row to catch dizziness, eye fatigue, visual noise, overlapping audio distortion, or cache regressions.
5. Verify all Hard Gates (`console.error === 0`, `pageerror === 0`, WebAudio alive, layout intact).

---

## Phase 5 — Decide & Log (`KEEP / REVISE / REVERT`)

Make an explicit decision:
- **KEEP**: clear improvement supported by live/multimodal evidence, zero regressions. Update checkpoint.
- **REVISE**: direction is right, one concrete flaw surfaced. Limit to **at most 2** quick
  revisions; **if improvement is still not clearly demonstrated after 2 revisions, default to `REVERT`**.
- **REVERT**: no clear gain, introduced fatigue/clutter, or failed hypothesis — cleanly
  restore only this iteration's files from the checkpoint and log the pattern under
  `Rejected / Reverted Patterns`.

Append an entry to `docs/game-improvement-log.md`:

```markdown
### Iteration N — <Short Title> (YYYY-MM-DD)
- **Area**: Core Gameplay / Game Feel / UI-UX / Visuals / Performance
- **North-Star Pillar**: 爽感 (Thrill) | 成就感 (Earned Mastery) | Both
- **Problem**: ...
- **Hypothesis**: ...
- **Minimal Change**: <files & summary>
- **Before vs. After Evidence**: <contact sheet / screenshots / bot delta / probe numbers>
- **Comfort & Repetition Check**: <pass / issues noticed>
- **Needs Human Verification**: <e.g., audio timbre / muscle feel / none>
- **Decision**: KEEP | REVISE | REVERT — <1–2 sentence rationale>
```

**Loop Transition**:
- If any Stop Condition, the **2-consecutive-REVERT circuit breaker**, or the mode iteration
  budget is reached → run a final adversarial review (if in Long-Horizon mode and changes were kept),
  then proceed to **Phase 7**.
- Every **3 iterations** (mandatory in Long-Horizon mode; recommended in Short Sprint) → run **Phase 6**
  before selecting the next experiment.
- Otherwise → loop back to **Phase 2** for the next highest-impact problem.

---

## Phase 6 — Periodic Step-Back & Adversarial Director Review

Pause implementation briefly and compare the current build against the **original
Phase 1 Baseline** (to prevent drift, clutter creep, or symptom polishing):
- *"Why is this game still not as fun as it could be?"*
- *"Have recent iterations been treating symptoms (polish) instead of root causes?"*
- *"If I removed 20% of the UI, effects, or mechanics, would the game get sharper?"*

In **Long-Horizon (`/goal`) mode**, you **MUST** launch a fresh read-only `research`
subagent using [references/director-review.md](./references/director-review.md), passing
it exact paths to your baseline & latest screenshots, contact sheets, and probe/bot logs.
Critically verify its findings against the running game before acting on them.

---

## Phase 7 — Visual Completion Artifact (2-Minute Human Sign-Off)

When a Stop Condition is reached:
1. Shut down the local `serve-web.cjs` server cleanly and normalize LF on any touched files.
2. Copy the best before/after images & contact sheets into the conversation artifact directory
   and write a user-facing **Visual Review Artifact** (Markdown Artifact with ````carousel`
   comparisons or an interactive HTML report) so the user can review everything in ~2 minutes:
   - **Milestone Outcome & Summary** vs. Phase 1 Baseline
   - **Before/After Visual Gallery** (desktop + mobile screenshots & motion contact sheets)
   - **Objective Probe & Bot Delta Table** (tests, console errors, `mainPack`, WebAudio peak, Bot metrics)
   - **Experiment Ledger** (`KEEP` vs. `REVERT` and lessons learned)
   - **Explicit Blind Spots** (`[Needs Human Listening/Playtest]`)
   - **Human Decision Queue**: top 2–3 subjective choices or next highest-value experiments (and ask whether to commit/deploy).
