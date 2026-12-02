---
name: gameplay-review
description: >-
  Diagnoses Pip's World (tesisgame) core loop, decision depth, action pacing and
  payoff, challenge fairness, progression, and replayability from a running build
  or headless simulation. Use before proposing gameplay changes or when evaluating
  why a mode (especially Jelly Words / WordJelly) is not fun enough.
---

# Gameplay Review (`tesisgame`)

Inspect and play the running game (via `node tools/serve-web.cjs --port 41773` and the
`browser` subagent, plus deterministic Godot headless checks) before proposing any
gameplay change. Never diagnose fun solely by reading `.gd` source files.

Read `AGENTS.md` and `docs/game-improvement-log.md` first so findings respect the
learning-game constraints and previously rejected experiments.

## Evaluation Dimensions

### 1. First 10 Seconds
- Can a first-time player immediately tell what to drag, what merges with what, what the stage goal is, and when to collect?
- How many seconds until the first genuinely satisfying merge/pop moment?

### 2. Core Action & Thrill Curve — 爽感 (The 100x Test + Contrast Peak)
- Identify the single action repeated most often (e.g., dragging root+picture or LvN+LvN in `WordJelly`, tapping to collect).
- Ask two questions:
  1. *Micro-thrill*: Does the basic drag/merge/pop still feel snappy, crisp, and addictive on the 50th–100th repetition without fatigue?
  2. *Macro-burst contrast*: Is there a dramatic emotional spike when triggering Lv2–Lv9 chain bursts, high combos, Boss ward shatters, or `POWER!` hits compared to ordinary Lv1 pickups? Flag flat, low-contrast pacing where big moments feel barely stronger than routine ones.
- Inspect: drag pickup latency, magnetic snap readability, 0ms A/V impact sync (`MERGE_IMPACT_P` / `pop_at`), hit-stop crispness, musical combo escalation, and speed of returning control.

### 3. Decision Space & Earned Mastery — 成就感
- List the real tactical decisions during a stage (e.g., collect Lv1 now for timer safety vs. greedily hold to merge Lv2–Lv5 chain bombs; protect combo chain vs. dodge Pirate Boss projectiles; timing companion skills & Auto Merge).
- Do NOT confuse mere physical dragging with meaningful decision-making.
- Check for each decision:
  - Are alternatives meaningfully different (real risk vs. reward)?
  - Does clever planning pay off noticeably better than mindless Lv1 tapping? (Verify `Skilled` vs. `Novice` Bot payoff multiplier when available.)
  - Does the player *feel* smart when a planned setup lands?
  - Do decisions evolve meaningfully across early stages, Boss encounters, and Challenge waves?

### 4. Pacing & Flow
- Flag: dead air waiting for continuous fill (`FILL_STREAM_SPEED_SCALE`), sluggish fusion/collection animations blocking input, repetitive stretches, sudden unexplained difficulty spikes, reward droughts, or overly frequent interruptions.

### 5. Challenge & Fairness
- Evaluate challenge for **adult players**: does the game respect player intelligence with real risk/reward, tactical tension, and skill expression—rather than feeling trivial or patronizing?
- When a player fails (e.g., stage timer expiry) or loses a combo, does it feel deserved, legible, and avoidable through skill?
- Flag excessive RNG dependence in word supply/spawns, hidden rules, or arbitrary Boss punishment.

### 6. Visible Power Growth & Conquest Ceremony — 局外成就感 & 重玩冲动
- Compare early play vs. mid-campaign vs. mastery play (Jelly upgrades Lv2–Lv9, Auto Merge, Star Charm, RPG stances/relics, Challenge boons).
- Ask:
  - Can the player **visibly feel themselves getting stronger** after upgrading or equipping a Boss relic (turning previously tight fights into dominant chain clears), rather than just seeing bigger abstract numbers?
  - Do milestones (3-star clears, Elite/Legend Boss kills, new Challenge records) deliver a weighty, earned sense of conquest?
  - *"After clearing or failing a stage, why would an adult player immediately press Next / Play Again?"*

## Required Output

Identify **at most 3** high-impact problems ranked by player impact (do not dump a long list of minor nits):
- `P0` — Core gameplay / decision / loop weakness
- `P1` — Major feel, pacing, comprehension, or progression problem
- `P2` — Polish issue

For each problem, state the causal chain:
`Observed evidence → Player consequence → Suspected root cause`

Then design **ONE** minimal, reversible experiment for the #1 problem:

```text
Problem:
Root Cause:
Hypothesis:
Minimal Change:
Expected Player Effect:
How To Verify (Live Browser + Headless Godot / Bot Probe):
Revert Plan:
```
