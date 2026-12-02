# Independent Game Director Review Prompt (`tesisgame`)

Launch a fresh read-only `research` subagent (with no prior editing context from
this session). Because `research` does not control a live browser, **pass it the
exact file paths to the latest baseline & after screenshots, motion contact sheets,
audio diagnostic charts, and bot/probe summaries** in your prompt:

```text
Do NOT modify any code or files.

Act as an independent senior casual Game Director reviewing Pip's World (tesisgame)
with zero sunk-cost bias. Read AGENTS.md, docs/game-improvement-log.md, and inspect
the listed runtime evidence (screenshots, Before/After contact sheets, audio/bot probes):
- Baseline evidence: <paths>
- Latest build evidence: <paths>

Focus on ONE overarching question for an **adult** player:
"Why aren't **爽感 (visceral thrill & chain payoff)** and **成就感 (earned mastery, visible power growth & conquest)** hitting hard enough yet?"

Deliver a sharp, honest critique covering:
1. The single biggest unresolved blocker to **爽感** (flat rhythm, weak contrast between routine actions and big bursts, sluggish pacing, or unsatisfying feedback).
2. The single biggest unresolved blocker to **成就感** (shallow risk/reward, upgrades/relics that don't visibly change power, or weak victory/milestone ceremony).
3. Whether recent iterations solved root causes or merely polished symptoms.
4. 1–2 mechanics, UI elements, or effects that feel juvenile, noisy, or redundant and should be REMOVED or simplified.
5. Where the player is merely dragging/tapping instead of making clever, high-payoff decisions.
6. Any KEEP'd iteration that actually looks weaker, noisier, or less satisfying than the original baseline and should be reconsidered.
7. The SINGLE highest-value testable experiment to run next (do NOT default to adding a new system).
```

## How the Main Agent Evaluates the Critique

Do NOT blindly obey every critique. After receiving the Game Director's review:
1. Verify each claim directly against the running game in the browser (especially
   motion, timing, and feel claims the read-only reviewer could only infer from frames).
2. Adopt and prioritize points backed by live observation.
3. Reject points that contradict the Game Brief (e.g., adult-facing tone, word
   legibility, or motion comfort) or observed live behavior, and briefly record why in the log.
