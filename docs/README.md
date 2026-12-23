# Documentation index

Use this index and the [project README](../README.md) for current guidance.
Dated plans and QA reports describe their own revisions; their feature lists,
commands, asset counts, and measurements may no longer describe the game.

## Maintained references

| Reference | Scope | Primary implementation |
| --- | --- | --- |
| [Gameplay](gameplay.md) | Jelly Words rules, controls, growth, worlds, rewards, and accessibility | `scripts/game_ui.gd`, `scripts/word_jelly.gd` |
| [Growth system](growth-system.md) | Word mastery, ten permanent ages, word library, and persistence | `scripts/growth_state.gd`, `curriculum.json` |
| [Curriculum research](vocabulary/growth-curriculum.md) | ESL sequence, editorial age cohorts, vocabulary coverage, and sources | `words.json` |
| [Development and deployment](development.md) | Build, hosting, embedding, and validation | `package.json`, `tools/build-web.cjs`, `tools/deploy-web.ps1` |
| [Performance assessment](performance.md) | Reproducible rendered workloads, paired comparisons, acceptance criteria, and measurement limits | `tools/benchmark-performance.cjs`, `tests/performance/main_scene_benchmark.gd` |
| [Chest performance](assets/chest-feel.md) | Theme motion, 2.65-second timeline, cancellation, sound | `scripts/chest_feel.gd`, `scripts/chest_view.gd` |
| [Asset index](assets/README.md) | Media generation, imports, licenses, fallback priority | `tools/`, `assets/`, associated JSON manifests |

Implementation and maintained tests settle discrepancies with old documents.
Build outputs under `build/` are generated evidence, not editable source.

## Historical records

- [QA index](qa/README.md): dated checks, removals, and validation limitations.
- [Changelog](../changelog.md): events in chronological context.

The active game mode is **Jelly Words** (`word_jelly`). The game is named
Pip's world. Memory, Match, Voice Pop, Phrase Builder, Jelly Match, Talk Quest,
Professional English, local names, identity avatars, leaderboards, and Pip's
room are retired. Old medal and preference records remain relevant to save
compatibility even though their collection UI is gone.
