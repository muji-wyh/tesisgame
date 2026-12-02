# Coin economy

## Current policy

Coins remain saved help for a difficult moment. Ordinary play is free, the
wallet starts at zero, and purchases never gate finishing or learning. Existing
balances and paid receipts keep their original amounts. New chest rewards
include Pip's level bonus. Auto Merge and targeted word-goal (family) merge
use differentiated capped per-use ladders, independent of the number of Jellies
merged, rewarding both manual construction and permanent progression.

The shared policy is [coin_economy.gd](../scripts/coin_economy.gd):

| Event or item | Values |
| --- | --- |
| Ordinary / tier-one chest | 75 + ceil(24 * Pip level / 99) coins |
| Levelled chest | The ordinary payout multiplied by chest level |
| Match Hint | 100, 150, then 200; no per-round use limit |
| Memory observation | A free initial 10-second observation, then optional 5-second reveals costing 100, 200, 300, then 300 |
| Auto Merge (Lv1-5) | 50 for the first successful use, 100 for the second, then capped at 150 per use |
| Auto Merge (Lv6-9) | Permanent -25 coin discount: 25 for the first successful use, 75 for the second, then capped at 125 per use |
| Pending word goal (family merge) | 25 for the first successful use, 50 for the second, then capped at 75 per use, with its own successful-use counter |
| Permanent merged Jelly levels, Lv2-Lv9 | 50, 100, 200, 350, 550, 800, 1100, 1500 (4,650 total) |
| Permanent Auto merge levels, Lv2-Lv9 | 50, 100, 175, 275, 425, 625, 875, 1175 (3,700 total); capacity rises from 3 at free Lv1 to 11 at Lv9, plus -25 in-round cost from Lv6+ |
| Permanent Star charm levels, Lv2-Lv9 | 50, 125, 225, 375, 600, 900, 1250, 1700 (5,225 total); +0.3s combo window and +3% fragment chance per level, wrong-merge grace at Lv2/Lv6, +8% Boss damage at Lv5 and +15% at Lv9 |
| Golden Crown prestige ranks (1-50) | Unlocked when all three permanent tracks reach Lv9; costs `1000 + 250 * (rank - 1)` coins per rank |
| Main-story Boss first-victory bounties | 100, 125, 150, 200, 250, 300, 350, 500 coins for Bosses 1-8 (1,975 total, one-time per Boss ID) |
| Pirate Mini-Raid clear bonus | +75 coins on chapter finale stages 27, 45, 54, 72, 81, 90 |
| Chapter Star Milestones | +100 at 12★, +200 at 21★, +350 at 27★ per chapter (one-time per chapter/threshold) |
| Survival Challenge bonuses | Cumulative `50 * k` coins every 5th stage reached (50 at Stage 5, 150 at Stage 10, 300 at Stage 15...), plus +75 New Record bonus when surpassing previous best at Stage 3+ |

Only successful per-round help purchases advance their item's price. All pending word goals
share one family-merge counter, separate from Auto Merge.
A new round resets the prices; a menu, pause, rejected
payment, or wallet retry does not. The current price is shown before purchase.
Auto Merge costs 50, 100, then 150 coins per use at owned Lv1-5, and drops by
25 coins (25, 75, 125) once owned Auto Merge reaches Lv6+. Targeted word-goal
family merges keep the accessible 25, 50, 75 per-use ladder so manual focus
and single-family assists stay cheaper than full-board Auto Merge early on.
Combining two bodies or many bodies has the same price at the same
successful-use tier.
Goal-family availability still reports legal merge metadata, including board
reduction; those values do not multiply the price. Generic
price and snapshot reads do not simulate a merge to calculate its cost.
Payment locks the selected price before calling the wallet. Existing paid
receipts retain their exact original amounts, including purchases made under
the previous quantity-based policy; retrying a receipt never reprices it.
Auto Merge launches an eligible pair every 100 ms. Each 320 ms flight can overlap
the next flight, then completes a 110 ms fusion and 30 ms settlement; the next
launch does not wait for that full sequence. It never collects the resulting
words. Naturally carried chest fragments still bank only when their words are collected.
Memory's Start matching action can skip either observation countdown; repeated
clicks cannot charge or extend a reveal.
The Treasure and paid +30 sec items are retired. Their old quote values remain
in archived analysis and immutable receipts, but no live view, model or wallet
adapter accepts a new purchase. This does not remove earned treasure or
Challenge time awarded once per complete target batch.

## Permanent Jelly upgrades

Lv1 is free on all three tracks. Higher levels unlock sequentially from the
map's Jelly Upgrades page with a single click that pays the remaining cost
(`price - funded`) to unlock the next level directly (preserving any saved
partial funding from earlier versions) and stay owned across rounds and all
Jelly World learning routes. When the saved balance is below the remaining cost
for the next level, the upgrade button explains the exact shortfall
(`Need N more coins`) without showing a storage error.
These prices do not reset with a round, and defeating a Boss no longer buys or
grants a level (instead paying a one-time Boss first-victory coin bounty). Any
locked level's actual collection ability, coin bonus and base Boss attack can
be previewed without spending or granting learning credit.

The first saved Stage 1 clear guarantees at least 50 clear coins with no chest.
The existing 75-coin base, star multipliers, and +20% Pure Clear bonus (when
finishing a first clear with zero paid powerups) are preserved rather than
replaced by a lower 50-coin payment. Once settlement is safely saved, an
introduction leads to an explicit 50-coin Lv2 purchase. The guide never pays or
grants the upgrade automatically and can be postponed without losing progress.

The same page offers three independent permanent tracks with differentiated
total costs (13,575 coins combined):

- **Merged Jelly** (4,650 total): `50, 100, 200, 350, 550, 800, 1100, 1500`.
- **Auto merge** (3,700 total): `50, 100, 175, 275, 425, 625, 875, 1175`. Free
  Lv1 handles up to three completed, collectable Jellies per purchase; each
  permanent level adds one, up to eleven at Lv9. Reaching **Lv6+** also grants
  a permanent **-25 coin in-round discount** on Auto Merge (`25 / 75 / 125`).
- **Star charm** (5,225 total): `50, 125, 225, 375, 600, 900, 1250, 1700`.
  Always active in campaign and Challenge: adds `+0.3s` combo timer and `+3%`
  fragment spawn chance per level, `1` wrong-merge combo grace at Lv2 (`2` at
  Lv6+), and **+8% Boss hit damage at Lv5** (**+15% at Lv9**).
- **Golden Crown prestige** (endgame coin sink): unlocked once all three tracks
  reach Lv9, offering up to 50 prestige ranks starting at 1,000 coins and
  increasing by 250 per rank (`jelly-prestige-v1:N`), displayed on the map and
  upgrades page.

Each Auto Merge completed product uses one output slot and remains separate for
the current use. Original ingredients and intermediate joins do not use slots;
every accepted path must still finish a legal word. Missing partners are never
invented: fewer legal paths produce fewer results, and no complete path means
no charge or partial spelling. Goal-family purchases and collection blasts have
no such capacity cap. The gameplay button's sourced gel-and-number badge always
shows the owned capacity, not the last level previewed or a countdown of
remaining matches. All quotes use the wallet's 25-coin purchase unit. Use
counters reset with a round; permanent capacity and the Lv6+ discount do not
reset.

| Owned Auto Merge level | Capacity | First use | Second use | Third and later |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 3 | 50 | 100 | 150 |
| 2 | 4 | 50 | 100 | 150 |
| 3 | 5 | 50 | 100 | 150 |
| 4 | 6 | 50 | 100 | 150 |
| 5 | 7 | 50 | 100 | 150 |
| 6 | 8 | 25 | 75 | 125 |
| 7 | 9 | 25 | 75 | 125 |
| 8 | 10 | 25 | 75 | 125 |
| 9 | 11 | 25 | 75 | 125 |

Campaign format 8 stores all three global upgrade levels (`level`,
`auto_merge_level`, `star_charm_level`), `prestige_rank`, partial 25-coin
`funded` balances, the Jelly introduction state, per-context `chapter_milestones`,
and one bounded, kind-specific pending quote. The quote is saved before the
wallet's exact debit (`jelly-charge-v1:...`, `jelly-level-v1:N`,
`auto-merge-level-v1:N`, `star-charm-level-v1:N`, or `jelly-prestige-v1:N`).
Ownership commits only with proof of that track's saved debit; reload and Retry
can complete a paid quote without another debit. Reading older campaign formats
(versions 1-7) migrates in memory without rewriting them or changing the wallet.

## Pip-level chest rewards

Pip's earned learning level runs from 0 through 99 and is independent of age.
Everyday vocabulary uses `growth.level`; professional vocabulary uses the
current career Pip level shown in the header. For chest tier `T` (ordinary
chests use 1) and Pip level `L`:

- Base: `75 * T`.
- Pip bonus: `T * ceil(24 * clamp(L, 0, 99) / 99)`.
- Total: base plus bonus.

| Pip level | Ordinary chest | Tier-six chest |
| ---: | ---: | ---: |
| 0 | 75 + 0 = 75 | 450 + 0 = 450 |
| 1-4 | 75 + 1 = 76 | 450 + 6 = 456 |
| 20 | 75 + 5 = 80 | 450 + 30 = 480 |
| 50 | 75 + 13 = 88 | 450 + 78 = 528 |
| 99 | 75 + 24 = 99 | 450 + 144 = 594 |

All modes use this increased `pip-chest-v2` policy for new quotes. The maximum
Pip bonus is 32% of the new base; absolute payouts are higher at every Pip level.
Random Jelly
collection bonuses, merge combo coins and professional learning-event credits
keep their separate fixed policies. Archived Treasure prices and grants did not
scale with Pip; that paid item is no longer available.

The first settlement presentation or claim reserves a durable quote containing
policy, chest tier, Pip level, base, bonus and total. Later level changes, reloads,
manual opening, Home and Play again reuse that quote. Reservation saves no coins;
payment commits the quote's exact total before reward consumption. An unpaid old
chest without a quote uses the current Pip level on its first reservation. An
already-paid legacy receipt keeps its original amount and receives no top-up.
Saved `pip-chest-v1` quotes remain valid and keep their original `50 + ceil(L / 4)`
per-tier amount, even if still unopened. Only a chest without an existing quote
uses the new formula on first reservation.

After opening, settlement shows the base, Pip level bonus and total. A duplicate
payment returns zero newly credited coins, but the displayed entitlement still
comes from the saved quote. Legacy paid receipts are described as previously
saved rewards because their historical Pip level is unknown.

The source-income and workload figures below use **Pip Lv0** unless stated
otherwise. At higher levels multiply only the chest-income component by
`(75 + ceil(24 * L / 99)) / 75`, up to 1.32; fixed collection/combo coins and costs do
not change.

## Jelly Words collection bonuses

A coin bonus is considered only when collecting a valid merged word. Lv1 always
pays zero bonus. Roots, picture pieces, partial spellings, and bodies without a
valid word cannot earn one. This level bonus is separate from manual merge combo
coins; dropping, selecting and moving a Jelly award neither. The displayed merge
level determines both probability and amount;
root count, mass, word length, and carried fragments do not affect either.

| Merged level | Chance on collection | Coins on a successful drop | Expected bonus per collected body |
| ---: | ---: | ---: | ---: |
| 1 | 0% | 0 | 0 |
| 2 | 12% | 50 | 6 |
| 3 | 22% | 100 | 22 |
| 4 | 32% | 150 | 48 |
| 5 | 42% | 200 | 84 |
| 6 | 52% | 250 | 130 |
| 7 | 62% | 300 | 186 |
| 8 | 72% | 350 | 252 |
| 9 | 85% | 450 | 382.5 |

The expected values are averages over repeated independent collections, not a
promise for any particular collection. Building higher levels consumes matching
words, so this table does not imply an income rate or a typical player level mix.

Identical words add their levels when merged, including different levels, provided
the total is at most nine. A LvN body therefore represents `N` completed Lv1 words,
regardless of the merge order. Divide each body's expected bonus by that source
count. The maximum is Lv9: `382.5 / 9 = 42.5` expected bonus coins per
source word. This counts completed words, not their component roots, and does not
award bonuses during upgrading. Collect starts ready words at 140 ms intervals;
its cadence does not change their reward probabilities.

With every natural fragment retained and eventually collected, ordinary supply
provides about 7.5 chest coins per source word in the long run. The modeled
chest share of expected chest-plus-collection coins is therefore at least
`7.5 / (7.5 + 382.5 / 9)`, exactly 15.00%, across any mix of collection levels.
At high levels, expected collection bonuses can exceed chest income per source word.
This comparison excludes the combo income described below. It is a long-run
budget bound under perfect retention, not observed player income or a guarantee
for one round; fragment thresholds, lost words, and purchase spending
can change a particular round's result.

Every accepted collection reserves one outcome under its existing collection
receipt before persistence. Eligible Lv2-9 collections draw once from the separate
coin random stream; Lv1 reserves zero without consuming a draw. A failed save,
pause, batch retry, or repeated tap reuses that decision and amount. Successful
commit pays at most once and leaves word, learning, and fragment settlement under
the existing transaction lifecycle. An upgrade that replaces a body invalidates
its obsolete pending collection receipt only when the merge commits.

## Ordinary source income and saving

At Pip Lv0, new chest rewards pay 75 coins per tier. Continuous modes unlock a chest at
four fragments and add one level per five further fragments. Below four fragments
the payout is zero; otherwise it is `75 * floor((fragments + 1) / 5)`.

| Mode | Source rule | Useful source-count budget |
| --- | --- | --- |
| Match | 50% chest chance, guaranteed after two dry completed rounds | 42.86 coins per completed five-pair round on average |
| Memory | Starts at the highest available chest level, currently 6; each mismatch removes one level down to zero | 450 coins for a perfect five-pair round, down to zero after six mistakes |
| Phrase | One ordinary chest after three phrases | 75 coins per completed round |
| Jelly Match | One fragment per three supplied word/picture pairs | About 5 chest coins per successfully collected pair in long runs |
| Jelly Words, collected at Lv1 | One fragment per two supplied words; no Lv1 coin bonus | About 7.5 chest coins per successfully collected ordinary word in long runs |
| Voice Pop | Each target has a 35% chest marker chance | Expected chest coins for 10 / 20 / 30 hits: 36.50 / 89.61 / 142.59 |

Match's expectation includes the three-round guarantee:
`75 / (1 + 0.5 + 0.25) = 42.86`. Memory grants its remaining chest only after the
whole round is completed; leaving an unfinished round earns nothing. Previously
earned Memory chests retain their original payouts.

Using chest income alone, collecting eight ordinary source words at Lv1 unlocks
the first 75-coin chest when every naturally marked half is collected in one
round. That chest can fund the first 50-coin Lv2 unlock or the first 25-coin
Auto Merge use at any owned capacity. Partial rounds can
finish below a chest threshold, and upgraded bodies combine source words, so
these are explicit planning units rather than observed player behavior.

Legacy unbound Jelly rounds provide seven source pieces every 20 seconds initially,
down to every 10 seconds after twenty successful word collections. For pictured
single-root words, two pieces form one source word, averaging 3.5 new words per
full dispatch over successive packets; multipart words need more pieces. Every four
collections reduce the next cycle's interval by two seconds; the interval is
fixed at dispatch and never shortens the countdown already running. Merging,
Auto Merge, and idle time do not advance that progression. At 7.5 chest coins
per source word, perfect Lv1 collection gives a theoretical automatic-supply
bound of 78.75-157.5 chest coins per minute for that two-piece vocabulary. This
excludes combo rewards and the opening board, assumes complete
collection, and is not a measured earning rate. Preview taps can release supply
early. These historical unbound-round estimates are not the current campaign's
income rate: fresh main recipes use the actual 21/7 workload, with cadence from
20 to 7.5 seconds. Fill follows real entrance availability, while full-board
recovery temporarily blocks new dispatch. Challenge starts with 75 seconds, accelerates its survival clock drain from Stage 3 onward,
and refunds only a complete batch (10, 8, 6, then 5 seconds across its phases);
it does not change any coin price, award, paid receipt or purchased ability.

## Reproducible workload scenarios

### Combo income

Successful manual merges and completed collections each add one to the Jelly
combo and refill its eight-second active-play window. An invalid merge or an
expired countdown resets the current chain, not its best count or saved coins.
Preview drops and stage changes do not directly alter it; pauses, save waits and
automatic matching freeze its clock. Paid Auto Merge and free collection-blast
matches neither advance nor pay the chain.
Automatic Collect advances it once for each committed word, without a combo
coin payout. Manual merges pay according to the count reached by that merge:

| Combo count | Coins per manual merge |
| --- | ---: |
| 1-2 | 0 |
| 3-5 | 1 |
| 6-9 | 2 |
| 10-14 | 4 |
| 15+ | 6 |

The cap is independent of visual ranks, which continue through D/C/B/A/S/SS/SSS.
Each paying action consumes two existing bodies and creates one, so extra
income is bounded by six coins per body removed through manual merging at chains
15+. Paid Auto Merge does not create combo income, and Treasure does not create
extra mergeable bodies or change rewards.

### Chest-only workload baselines

The report drains real source packets and models 20, 40, or 60 supplied two-chunk
words with independent 60% or 100% collection success. Each source word is
collected at Lv1, so these scenarios have zero level-based collection bonuses.
The table isolates chest income and excludes the separate manual combo rewards
above. Upgraded collection probabilities and expectations appear in a
separate report table. The source-normalized bound above assumes perfect
retention; these finite workloads use their exact fragment-threshold distributions.

Chest income uses the full binomial fragment distribution and actual reward
thresholds. The Treasure columns below are archived, retired-item comparisons,
not available purchase options. Paid scenarios assume an existing wallet can afford each purchase;
negative net values mean savings are spent. Treasure calculations optimistically
retain every injected fragment. Auto Merge uses the same completed workload,
without treating convenience as new supply. Each modeled Auto Merge purchase
uses all 11 owned Lv9 output slots with a two-piece root/picture path per
output, removing 11 board bodies. Its first use costs 25 coins, the same as a
purchase with fewer legal paths or a different owned capacity. One session is
one fresh round.

| Supplied words | Collection chance | No paid aid: expected coins | One Treasure: net coins | One Auto Merge: net coins | Three Treasure uses: net coins |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 20 | 60% | 74.37 | -49.85 | 49.37 | -599.99 |
| 20 | 100% | 150.00 | 3.57 | 125.00 | -540.31 |
| 40 | 60% | 164.55 | 40.10 | 139.55 | -509.99 |
| 40 | 100% | 300.00 | 153.57 | 275.00 | -390.31 |
| 60 | 60% | 255.00 | 130.00 | 230.00 | -420.00 |
| 60 | 100% | 450.00 | 303.57 | 425.00 | -240.31 |

The archived policy allowed the smallest modeled workload to save while buying
one Treasure every three fresh rounds on average under the increased chest policy.
Repeated purchases still consume savings. Three archived Treasure purchases cost
900. Three Auto Merge uses cost 300 in total at owned Lv1-5 (`50 + 100 + 150`)
and 225 at owned Lv6-9 (`25 + 75 + 125`). Three family-merge uses cost 150
(`25 + 50 + 75`) through their independent counter. Later uses stay capped at
150 (125 at Lv6+) for Auto Merge and 75 for family merge within that round.

## Archived retired-Treasure comparison

For every existing fragment total from 0 through 100, the regression suite checks
all awards from 2 through 8. The largest extra chest payout is two levels, or
150 coins at Pip Lv0 or 198 at Pip Lv99, below the first 200-coin price. Even
perfect fragment luck consumes at least two saved coins at the maximum Pip bonus.
Across all five upgrade offsets, uniformly distributed
fragment awards return 75 coins on average at Lv0. A particular offset gives
42.86-107.14 expected extra coins. These calculations cover Treasure's injected
fragments; independent level-based word collection bonuses are not a refund
created by buying fragments.

## Saves and validation

Wallet version 4 stores immutable chest quotes alongside exact positive coin
credits, preserving v1-v3 balances and receipt identities. New quotes use a
75-coin per-tier base; legacy fixed credits and purchase prices retain their
50-coin unit. Pip and combo bonuses can be smaller.
Atomic debit/credit behavior is unchanged. Existing balances and
receipts are not reset or recomputed. A combo payment saves before consuming
the merge inputs or advancing its count; a failed save pauses new actions until
Retry saving repeats the same receipt and amount. Pending saved chests keep their original
tiers and payouts. Collection presentation never writes a second payment.

Run the reproducible report:

```powershell
node tools/run-godot.cjs --headless --path . --script res://tools/coin-economy-report.gd
```

Run policy, supply, budget, legacy-quote, wallet, and level reward checks:

```powershell
node tools/run-godot.cjs --headless --path . --script res://tests/godot/coin_economy_tests.gd
node tools/run-godot.cjs --headless --path . --script res://tests/godot/word_jelly_model_tests.gd
node tools/run-godot.cjs --headless --path . --script res://tests/godot/word_jelly_morphology_tests.gd
```

Coverage includes Lv1 zero rewards, both sides of every eligible level's random
boundary, mass-independent odds and amounts, higher-level upgrades, coin-stream
independence, mixed batches, persistence retries, pause/reentry, and once-only
credit. Existing wallet and reward-flow suites cover saved receipts, migration,
partial writes, and concurrent-session conflicts.
