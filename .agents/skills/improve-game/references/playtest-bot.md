# Dual-Persona Headless Playtest Bot (`tesisgame`)

Playing 1 stage manually in the browser tests feel and UI, but cannot reveal
difficulty cliffs, unwinnable boards, economy drift, or whether player decisions
genuinely beat mindless tapping.

For **Core Gameplay / Difficulty / Pacing / Progression** milestones in Long-Horizon
runs, drive `WordJellyModel` (`scripts/word_jelly_model.gd`) headlessly in Godot
(`--headless --path . --script ...`) across **50–100 fixed seeds** per comparison.

## Two Required Bot Personas

1. **Novice / Greedy Bot**:
   - Performs the first legal root/picture merge it sees and immediately collects
     Lv1 merged words without saving pairs for Lv2+ chain bursts or dodging Boss telegraphs.
2. **Skilled / Strategic Bot**:
   - Prioritizes stage goal words, saves matching Lv1 words to upgrade into Lv2+ chain
     bursts when safe, chains actions within the combo timer, dodges telegraphed Boss
     projectiles by repositioning, and uses companion skill / Auto Collect strategically.

## Metrics to Compare (Before vs. After, Identical Seed Set)

| Metric | What It Catches |
| --- | --- |
| **Stage Clear Rate** (Novice vs. Skilled) | Difficulty spikes, unwinnable stages, or trivial autopilot |
| **Mastery Payoff Ratio** (`Skilled / Novice` score, coins, stars & burst clears) | Core **成就感** probe: if strategic Lv2+ upgrading/chaining barely beats mindless Lv1 tapping, planning feels unrewarded |
| **Chain Burst Frequency & Peak Cascade Size** | Core **爽感** probe: how often players hit multi-tile Lv2–Lv9 domino chains per stage (too rare = flat; every click = no contrast) |
| **Dead-State / Soft-Lock Rate** | Boards with zero legal merges/collects or stuck state transitions |
| **Timeout / Fail Reason Breakdown** | Unfair timer pressure or Boss lockouts dominating losses |
| **Time / Moves to First Merge & First Chain Burst** | Sluggish stage opening or delayed first thrill peak |
| **Average Stage Duration & Star Distribution** | Stages running far outside the 1.5–3 min target or skewed 1★/3★ curve |
| **Progression Power Delta** (Lv1 vs. Lv4+ / Relics) | Whether permanent upgrades produce unmistakable real-power growth (**成就感**) |

## Guardrails

- **Never game the bot metric**: raising clear rate by removing meaningful choices is a regression.
- **Zero save contamination**: run headless bots purely against in-memory `WordJellyModel`
  instances (never touch real user campaign/wallet config files).
- **Bot numbers inform hypotheses; live browser play + human playtest decide fun.**
