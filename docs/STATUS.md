# Bramble · 13 December 2026

**The next build should make you want another game.** Play a shop, risk something, discover a way to use your formation differently and see why it worked. The previous v0.11 roadmap is suspended. This page is the one place that sets priorities.

The owner's brief on 12 December was to keep “the idea of improving every turn that Galaxy does” and “the depth that having a shop system had”. On direction, “maintaining direction became exhausting”. Bring one playable choice and a recommendation. A reaction tells us what to explore. It doesn't settle a rule.

## Resume · 13 December

- Owner: Astra on the Windows desktop. Use the Optiplex for bounded checks on a matching copy. The other projects have their own workloads.
- Branch: `experiment/living-grove`
- Playable: `09fb93de`
- Handoff: [Living Grove](orchestration/grove.md) is the owner's 13 December request to keep pushing on all 14 original criteria while they are busy. Desktop Astra owns `grove-13dec` until 16 December 2026, 15:30 Sydney (+11). Hourly continuations and final wrap-up in this same session. Check the reservation and newer owner messages.
- Next: Try [Gate Warden](orchestration/resume.md) before watching the film. Now try a second Guard. On 230 the same trick rarely works alone. The lead and focused workers are testing a second guided turn, Root on a full board and a private portrait preview.
- Proof: Windows launcher and 33 checks passed. Real pointer runs on 104 covered the old boards, live replay from the shop, both placements, combat and retry. The Linux gate last passed at `bf9a0102` with the shared replay fix. Changes since then are in practice and its documentation.
- Pending: No human playtest yet. The [rematch](design/shop-experiment.md) worked with two different shops. How often can a player spot the chance in time? Hoarding, newcomer setup and listening on speakers remain open. No regular game rule changes.

Read [why these choices matter](design/judgment.md) and [how to resume](orchestration/resume.md). Replace this short checkpoint as work changes. Keep unfinished changes, active jobs, the last good commit and reproduction instructions accurate.

## Next · Why change my formation?

1. **Test the championship turn.** Ordinary Forage, seed 230, field 2840. On turn 13 refresh once. Try Bitter Toad, Thimble Sentinel and The Old Hedge together. Which two allies should get Root? Compare leaving out any one purchase. See `.copies/grove-hunt/`. The private Squire opponent on 190 made most fights hopeless. Leave it parked.
2. **Look for a reason to plan before turn 8.** You rarely meet a rival twice in the early shops. Is a glimpse of one card from their last fight enough to make you move a unit? Try 103 on field 1824. Keep previews confined to completed fights. Leave the shop quiet until the player looks.
3. **Change a purchase.** On 226 Horde-runner inherited extra Attack from Graft and passed it on, then came back without the bonus. All ten lines still lost. On 177 a meal let a Hopper kill a Knight with help from Thorns. The winning meal had more of both stats for the same price. Look for a real sacrifice before adding another source of stats. See `.copies/grove-underdog/` and `.copies/grove-mealtime/`.

Watch for the player noticing a missed opportunity and wanting another try. If a different move draws that reaction, follow it. No individual card or rule here is permanent.

## Parked

New tribes, hero powers, comprehensive balance runs, the four Badger and Overrun decisions, Reserve tuning, a full keyword rewrite, the remaining glass layouts, mobile redesign and rulebook completion can wait. Reopen a specific item if it blocks the current playtest. Keep the [owner's ideas](design/owner-ideas-log.md), [taste examples](design/owner-taste.md) and [rules questions](design/review-queue.md) as references. Old workstreams, assurance boards and council proposals assign no work.

## What runs today

The comparison build is `efdc799c` from 10 December. Five tribes and eight shared units give 104 shop units. Every tier offers five units and two spells, with three ordinary placeholder spells. Gold carries. Slots form a staggered 4–3 board. Draws have fixed weights with no shared pool. Seven recorded opponents play against you. The buy screen uses the new glass shop, the fight room the older layout. The game works end to end. Balance and replay appeal remain open.

[Rulebook v0.11](design/rulebook.md) records decisions and proposals. [Rules code](../src/core/README.md) and [card data](../src/content/) show what ships. The [November build notes](ideation-track-2/README.md) are historical. [Repository handover](orchestration/restart.md) covers branches and recovery.
