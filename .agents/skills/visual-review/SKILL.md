---
name: visual-review
description: >-
  Audits Pip's World (tesisgame) visual hierarchy, UI/UX clarity, desktop and
  mobile high-DPR layout, Storybook 2.5D asset cohesion, VFX signal-to-noise,
  and visual/motion comfort from rendered screens. Use for UI/visual critiques
  or before visual polish work.
---

# Visual and UI Review (`tesisgame`)

Inspect the running Web build (`http://127.0.0.1:41773/`) across representative
viewports — at minimum **desktop landscape (`1280×800`)** and **mobile portrait
(`390×844`)** — and capture screenshots of multiple states (`home/map`, `active board`,
`peak merge/collect impact`, `Boss battle`, `settlement/fail`). Do not judge visuals
from `.gd` or `.gdshader` files alone.

Follow [docs/assets/art-direction.md](../../../docs/assets/art-direction.md) and pair
with `.agents/skills/game-taste/SKILL.md` for deep craft or asset-replacement decisions.

## Evaluation Checklist

### 1. 5-Second Product Test
- Ask: *"If an adult casual/indie gamer saw this screenshot for 5 seconds with zero context, would it look like a refined, cohesive, shipped game—not a kids' learning app or unfinished prototype?"*
- Point out specifically what reads as juvenile, unfinished, clipped, cluttered, generic, or visually mismatched.

### 2. Visual Hierarchy & Dominance
- The player should distinguish in one glance:
  1. Primary playfield & interactive jellies (word text, picture art, level badge `1`–`9`) — must visually dominate
  2. Current stage goal / timer / Boss threat
  3. Secondary controls / HUD (`Collect`, `Auto merge`, `Skill`, `Finish`)
- Prefer **removing or simplifying** noisy chrome before redesigning it.

### 3. UI/UX & Mobile High-DPR Ergonomics
- Check: typography legibility & contrast (including locked stage numerals and word labels on colored gels), pill/9-slice clipping at high DPR, button/banner overlaps (e.g., map `Claim` banners vs. stage nodes), touch reach, and safe areas.

### 4. Art Direction & Asset Cohesion
- Anchor against the strongest shipped **Storybook 2.5D** pieces (3D Atelier chests, 3D Pirate Boss, 3D Fluent vocabulary stills, Blender 3D diorama map islands & gel skins).
- Ask: *"Do characters, jellies, backdrops, icons, fonts, and VFX belong to the same sunlit miniature world?"*
- Flag placeholder-looking or flat/clashing assets. For each weak asset, decide whether to **remove, simplify, recolor, animate, or replace with sourced/rendered production art** (recording provenance in `docs/assets/`).

### 5. VFX Escalation, Conquest Ceremony & Motion Comfort
- **Visual Thrill & Mastery Escalation**: Does the visual language create unmistakable tier contrast between ordinary Lv1 pickups, Lv2–Lv4 bursts, Lv5–Lv9 spectacle, Boss shield breaks / `POWER!` hits, and stage-clear / Boss-defeat victory ceremonies? Flag flat celebrations or weak upgrade/unlock reveals that undercut **爽感** and **成就感**.
- Every VFX (hit-frames, jelly splatters, shock-rings, fireworks, Boss shockwaves) must communicate gameplay state — never obscure word spellings, pictures, or level numerals (`1`–`9`).
- Check for **motion comfort**:
  - Outer scenery (`JellyBackdrop`) stays positionally calm during ordinary merges/pops (light glow pulse only; dramatic parallax kick reserved strictly for rare Boss heavy/finisher beats).
  - Board dip stays critically damped (`<= 3px`, zero multi-cycle horizontal shake).
  - Verify `reduced_motion = true` cleanly suppresses intense motion and flashes.

## Required Output

Distinguish **directly observed** findings (citing screenshot path and viewport) from **inferred** issues.
Return:
1. **Biggest visual weakness** (with concrete screenshot evidence)
2. **Biggest UI/UX weakness**
3. **Most inconsistent or placeholder-quality asset**
4. **Highest-value coherent visual improvement** (and what can be removed/simplified first)
