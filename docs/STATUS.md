# Bramble · 13 December 2026

**The next build should make you want another game.** Play a shop, risk something, discover a way to use your formation differently and see why it worked. The previous v0.11 roadmap is suspended. This page is the one place that sets priorities.

The owner's brief on 12 December was to keep “the idea of improving every turn that Galaxy does” and “the depth that having a shop system had”. On direction, “maintaining direction became exhausting”. Bring one playable choice and a recommendation. A reaction tells us what to explore. It doesn't settle a rule.

## Resume · 13 December

- Owner: Astra on the Windows desktop. Use the Optiplex for bounded checks on a matching copy. The other projects have their own workloads.
- Branch: `experiment/living-grove`
- Playable: `6833b142`
- Handoff: [Living Grove](orchestration/grove.md) is the owner's 13 December request to keep pushing on all 14 original criteria while they are busy. Desktop Astra owns `grove-13dec` until 16 December 2026, 15:30 Sydney (+11). Hourly continuations and final wrap-up in this same session. Check the reservation and newer owner messages.
- Next: Start with [Last Three](orchestration/resume.md). Win cheaply, then try to win and level in the same turn. The two-shop challenge 21 Gold tests a different route. `--ribbon` adds a possible Keepsake in ordinary practice. No permanent rules have changed.
- Proof: Windows launcher and clean rebuild, 52 checks, three challenge launchers and 22 scripts through lint and formatting at `6833b142`. Compared all three openings after the practice fingerprint changed. Only recording IDs changed. Linux checks on `1dee3f38` passed except the serial suite, which hit 600 seconds. Repeating on one low-priority core with more time.
- In flight: The next practice build adds clearer signals for a replacement, Venomous and a sale that feeds a Gorger. Check native workers, the gate and the launchers in `.copies/grove-loom/` before resuming. The tested fallback above has a verified Optiplex bundle. No new human playtest or speaker check.

Read [why these choices matter](design/judgment.md) and [how to resume](orchestration/resume.md). Replace this short checkpoint as work changes. Keep unfinished changes, active jobs, the last good commit and reproduction instructions accurate.

## Next · What would I do in a fresh game?

1. **Make the first gamble worth taking.** On turn 5 of 308 I’d still take Family Crest. Find a visible reason to take Ribbon and change a purchase *before* knowing the matchup three turns later. Keep the early plan if it can lead to more than one profitable formation. [Hunting cheap twins](design/shop-experiment.md) lost more comparisons than it won against looking for an upgrade.
2. **Give the opponent a plan I can disrupt.** An Adder can beat a huge Guard, but on the ordinary field that same shop meets a ghost. Give a second rival a recognisable plan that asks a different question from the reserve rival. Compare how often the scout actually changes a buy. Keep a field to play against where the same answer fails.
3. **Make late gold earn its place.** Selling one Mouse a turn earlier can open a new shop or feed a Gorger twice. It matters which card you buy, where you put it and what you sell first. Look for more of these choices in ordinary games. Keep the late rebuild from 112 while cutting the empty actions on 114. Revisit Graft alongside that test.

The strongest decisions still come from selected turns. The gaps to an eight are most obvious in opponent variety, how often a mixed build changes direction, the work of shopping late and what a newcomer can see unaided. [Original criteria](orchestration/grove.md) still apply.

## Parked

New tribes, hero powers, comprehensive balance runs, the four Badger and Overrun decisions, Reserve tuning, a full keyword rewrite, the remaining glass layouts, mobile redesign and rulebook completion can wait. Reopen a specific item if it blocks the current playtest. Keep the [owner's ideas](design/owner-ideas-log.md), [taste examples](design/owner-taste.md) and [rules questions](design/review-queue.md) as references. Old workstreams, assurance boards and council proposals assign no work.

## What runs today

The comparison build is `efdc799c` from 10 December. Five tribes and eight shared units give 104 shop units. Every tier offers five units and two spells, with three ordinary placeholder spells. Gold carries. Slots form a staggered 4–3 board. Draws have fixed weights with no shared pool. Seven recorded opponents play against you. In that build the fight room uses the older layout. Today’s practice game keeps the table through the fight and adds guided turns, Keepsakes and replay. Balance and replay appeal remain open.

[Rulebook v0.11](design/rulebook.md) records decisions and proposals. [Rules code](../src/core/README.md) and [card data](../src/content/) show what ships. The [November build notes](ideation-track-2/README.md) are historical. [Repository handover](orchestration/restart.md) covers branches and recovery.
