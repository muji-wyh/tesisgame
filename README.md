# Pip's world

A Godot game delivered as a static website for English learners. Gameplay,
audio, animations, and local progress run on the device. The browser shell
handles loading, accessibility, and audio recovery.

[Play the deployed game](https://gentle-forest-02ff42900.3.azurestaticapps.net/)

## Current game

- **Jelly Words:** explore a scenic 99-stage journey with fixed per-word collection goals, three-phase countdowns and best-star ratings. Complete and settle a stage to return to the map and unlock the next; replay cleared stages for better stars. A 90-second survival Challenge refunds time only for a complete batch and keeps at most eight active targets. Build reviewed words and their pictures in a seven-column, eight-row well; identical merged words add levels, capped at Lv9 while retaining fragments. Higher levels are permanent coin upgrades, not Boss rewards. The first clear funds and introduces the 50-coin Lv2 unlock; every level's real ability can be previewed before purchase. Automatic matching and pickups extend the eight-second combo; paying manual merges show **COMBO BONUS** and coins flying into the rolling wallet. Auto Collect uses a 120 ms beat and records collection proficiency. Lv2–9 collection blasts mark and auto-match other bodies; hit stop holds/slows the world without dimming. Board explosions stay compact, while separate top-popover fireworks retain their large bloom.
- **Growth:** everyone starts at Lv0 with Baby Pip. Each word needs three consecutive correct answers in Jelly Words. A wrong answer resets the involved words. First-time word mastery increases Lv up to Lv99; mastering the entire current age cohort grows Pip and unlocks the next cohort, through Age 12+. Earned levels and ages never decrease.
- **Word Library:** the progress bar opens all words in a selected age cohort, including saved mastery and pronunciation. Other ages load when viewed; the next age preloads at 90% mastery of the current cohort. Gameplay uses only current-age questions. Later ages can be previewed but cannot be selected to skip progression. The 1,550-word curriculum is an editorial English-as-a-second-language sequence, not a developmental assessment.
- **Pip:** ten stage appearances and cumulative action repertoires accompany growth. Run `npm run preview:pip` to review the assets at [localhost](http://127.0.0.1:41774/). The asset preview is not published with the game.

Jelly Upgrades also has an independent Auto merge track: free Lv1 handles up to
three completed, collectable Jellies per use, and each permanent level adds one, up to
eleven at Lv9. Increasing coin prices buy capacity without changing the existing
per-use price. The gameplay button's gel-and-number badge shows the owned output
capacity. Finished results remain separate during that use; fragments and
intermediate joins do not consume output slots. An accepted click starts a brief
hit-stop before its automatic flights.
Hover or focus Auto merge to highlight exactly which board Jellies its next use
will consume, including intermediate ingredients, without spending or pausing.
Leaving or activating clears that preview rather than latching selection.
- **Settings and treasure:** Jelly Words end-of-round settlement and existing chest rewards remain available. Usernames, identity avatars, leaderboards and Pip's room have been retired.

Jelly Words shows a brief end message and a distinct sound before opening
settlement. Tap the header's Pause control (or press P) to pause and Resume to
continue; pull the same control down to finish. Pause uses only a mild shade, no
dialog or tooltip, and a gentle continuous gel tug with a fixed hit target.
Jelly Words stages practise 3, 4, 5, 6, 7, then at most 8 words, with a current-word
goal list reserved in a vertical column to the left of the board on phones and
larger screens. Illustrated cards retain their exact prices, progress counts,
background fill and completion checks; longer lists scroll vertically. Collection blasts visibly
hold for 100 ms and slow the world until their outward marks finish.
New chest quotes across all modes pay `75 + ceil(24 * Pip Lv / 99)`
coins per chest tier; previously reserved quotes and paid receipts keep their
original amounts.
Thirty increasingly ornate real-3D chest tiers use nine acquired box families
and sourced three-dimensional fittings, not thirty native source meshes.
New chest upgrades stop at Lv30. Campaign stars weight newly settled chest and
clear rewards by 1x, 1.5x or 2x without multiplying already-paid pickup/combo coins.

Fresh main attempts use tighter, multipart-aware 21/7 time budgets while keeping
the basic first stage at 90 seconds. Later full-board warnings require two,
three or four reachable spaces instead of resetting after one; recovery briefly
blocks new supply without cancelling airborne Jellies. A saved uncleared
frontier can only tighten its pressure, never reroll its words or alter a cleared
replay, pending payout or owned upgrade. Challenge awards 12, 10, then 8 seconds
per complete batch across its phases, not ten seconds per individual word.

Startup opens the shared Home before downloading vocabulary media. Everyday play
or browsing loads the current learning age's pictures, animations and recorded
words on demand. The next age preloads at 90% mastery of the current age; browsing
another age downloads that age on demand. Shared music and game
effects remain in the core pack. Browsers still require a trusted interaction
to enable playback. Pip ignores another manual tap until the
current gesture finishes. Reduced motion keeps readable state and simpler
feedback. Touch, keyboard, and Xbox controller input share the game controls.

Detailed rules and behavior:

- [Gameplay reference](docs/gameplay.md)
- [Growth rules and persistence](docs/growth-system.md)
- [Pip stage art and voices](docs/assets/pip-growth.md)
- [Chest timing, sound, and input handling](docs/assets/chest-feel.md)

## Run and build

Install **Godot 4.7**, its matching **Web export templates**, and **Node.js 24**.
Put `godot` on PATH or set `GODOT_BIN` to the executable path.

Before building a fresh checkout, restore the licensed animated chest inputs
under `assets/chests/`. These models stay local and ship inside the compiled game pack.

```powershell
npm ci
npm start
```

This imports resources, exports the game, and serves it at
`http://127.0.0.1:41773`. To build or serve separately:

```powershell
npm run build:web
npm run serve:web
```

The complete `build/web` directory is the deliverable. Deploy all engine,
core and vocabulary packs, worklet, configuration, and Brotli files together to a static HTTPS
host; do not open the export with `file://`. Hashed assets support immutable
caching, while HTML revalidates. The single-threaded Compatibility export needs
WebGL 2, without SharedArrayBuffer or cross-origin isolation.

The maintained shell is `web/shell.html`; exported HTML is generated. Edit the
native project through `project.godot`. Source assets and import metadata are
maintained; `.godot`, exports, and QA captures are local build products.

## Verify

```powershell
npm test
npm run test:browser
```

`npm test` imports and runs each native and Node suite once. Browser testing
builds and exercises the exported Godot game. Run Godot imports, native tests,
exports, and browser jobs sequentially against one checkout. To inspect or run
focused suites:

```powershell
node tools/run-tests.cjs --list
node tools/run-tests.cjs word-jelly
node tools/run-tests.cjs growth
npm run test:chest-charge
```

WebKit emulation does not verify physical Safari audio or keyboards.
Real-device checks remain necessary.

## Deploy

With Azure CLI signed in and the Static Web Apps CLI installed:

```powershell
npm run deploy
```

The script builds and publishes to the configured `tesisgame` Azure Static Web
App. It verifies the target and keeps the deployment token in the process
environment. It does not commit or push Git changes. A successful build records
source and output fingerprints outside the published directory. Use
`npm run deploy -- -SkipBuild` to publish that verified export; deployment refuses
missing, stale, altered, or incomplete builds before contacting Azure.

See [development and deployment](docs/development.md) for the hosting target,
iframe permissions, cache behavior, audio recovery, and detailed verification.

## Source and documentation

`words.json` is the canonical vocabulary. All 1,550 recorded pronunciations and eight
spoken prompts use the approved Microsoft Ava Neural voice (`-15%` rate, `+8Hz`
pitch). [Voice regeneration](docs/assets/ava-voice.md) uses Python, `edge-tts`,
and FFmpeg; ordinary builds and playback use the bundled WAVs offline. Some optional artwork and
sound overrides come from user-provided licensed sources and remain outside
Git. Clean checkouts use the tracked fallbacks. Their rights are independent
of the repository's code license.

- [Documentation index](docs/README.md): current references and source ownership.
- [Asset index](docs/assets/README.md): generation, import workflows, and provenance.
- [Dated QA evidence](docs/qa/README.md): scope, outcomes, and known limitations.
- [Changelog](changelog.md): historical changes, not a list of current features.

Memory, Voice Pop, Match, Phrase Builder, Jelly Match, browser speech recognition,
Talk Quest, Medals and Words collection pages, Learn/Sky/Listen modes, speaker
enrollment, and multiplayer recognition have been retired. Saved reward and legacy
preference data remain for compatibility; local player profiles do not store
voiceprints. Historical documents must not be used as instructions to restore
retired features.
