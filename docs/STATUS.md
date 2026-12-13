# Bramble · 13 December 2026

**The next build should make you want another game.** Play a shop, risk something, discover a way to use your formation differently and see why it worked. The previous v0.11 roadmap is suspended. This page is the one place that sets priorities.

The owner's brief on 12 December was to keep “the idea of improving every turn that Galaxy does” and “the depth that having a shop system had”. On direction, “maintaining direction became exhausting”. Bring one playable choice and a recommendation. A reaction tells us what to explore. It doesn't settle a rule.

## Resume · 13 December

- Owner: Astra on the Windows desktop. Use the Optiplex for bounded checks on a matching copy. The other projects have their own workloads.
- Branch: `experiment/living-grove`
- Playable: `0987f477`
- Handoff: [Living Grove](orchestration/grove.md) is the owner's 13 December request to keep pushing on all 14 original criteria while they are busy. Desktop Astra owns `grove-13dec` until 16 December 2026, 15:30 Sydney (+11). Hourly continuations and final wrap-up in this same session. Check the reservation and newer owner messages.
- Next: Can one gold buy the right kind of Hopper? Test the two opposing needs in the Green Recruit sketch below. Check the final work against newer owner directions and preserve [the playable fallbacks](orchestration/resume.md).
- Proof: The snapshot passed the guided launcher and 22 focused Windows checks. The complete Linux gate passed at `bf9a0102` with the shared replay fix. The Optiplex rendered the turn 5 comparison, Badger counts, opening hints, a first purchase, rematches, the film and a turn 9 retry from results. [Play the film turn](../tools/shop_trial/README.md) to see why a Mouse can hit harder after a Knight falls. [Shop evidence](design/shop-experiment.md) includes the opposing move.
- Pending: No human playtest yet. Plain autoplay used a Keepsake by turn 8 in just 7 of 24 games. The two choices both fired in 19 of 24 shops when deliberately set up. Hoarding remains strong. The Grudge comparison is in the recruit screen only. Speakers and a clean new player's machine still need a try. The shared replay screen now preserves the original events. No regular game rule changes.

Read [why these choices matter](design/judgment.md) and [how to resume](orchestration/resume.md). Replace this short checkpoint as work changes. Keep unfinished changes, active jobs, the last good commit and reproduction instructions accurate.

## Next · What did I suddenly want to buy?

1. **A shop purchase can be worth more dead.** Try a Green Recruit whose Hopper spends the last card added to Compost this shop for its printed stats. Does the player sacrifice a 3/10 Scout for survival or a 10/5 Fencing Master for a kill? The private sketch lives in `.copies/grove-orchard/`. Challenge it with an ordinary purchase and a player already using Gorger. It could become a routine sale. No adoption yet.
2. **Make rematches worth planning for.** The last battle now tells you what a rival managed to do. Find an opponent where that memory changes the next purchase. A plan that only works with advance knowledge of a hidden board teaches the wrong thing. Inspect the five Horn rivals who made it work and the six who didn't. Keep the human and rival rules identical.
3. **Give levelling a credible rival.** On seed 102 a front-line Wheat Raider feeds a Blackthorn Sapling, making staying on tier 2 tempting. Advancing a golden’s savings by a turn made little difference. Look for a reason to buy in the middle turns that becomes more interesting when you wait. Keep checking the offer, its cost and the consequences in the next two fights.

Watch for the player noticing a missed opportunity and wanting another try. If a different move draws that reaction, follow it. No individual card or rule here is permanent.

## Parked

New tribes, hero powers, comprehensive balance runs, the four Badger and Overrun decisions, Reserve tuning, a full keyword rewrite, the remaining glass layouts, mobile redesign and rulebook completion can wait. Reopen a specific item if it blocks the current playtest. Keep the [owner's ideas](design/owner-ideas-log.md), [taste examples](design/owner-taste.md) and [rules questions](design/review-queue.md) as references. Old workstreams, assurance boards and council proposals assign no work.

## What runs today

The comparison build is `efdc799c` from 10 December. Five tribes and eight shared units give 104 shop units. Every tier offers five units and two spells, with three ordinary placeholder spells. Gold carries. Slots form a staggered 4–3 board. Draws have fixed weights with no shared pool. Seven recorded opponents play against you. The buy screen uses the new glass shop, the fight room the older layout. The game works end to end. Balance and replay appeal remain open.

[Rulebook v0.11](design/rulebook.md) records decisions and proposals. [Rules code](../src/core/README.md) and [card data](../src/content/) show what ships. The [November build notes](ideation-track-2/README.md) are historical. [Repository handover](orchestration/restart.md) covers branches and recovery.
