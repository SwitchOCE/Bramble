# Bramble · 13 December 2026

**The next build should make you want another game.** Play a shop, risk something, discover a way to use your formation differently and see why it worked. The previous v0.11 roadmap is suspended. This page is the one place that sets priorities.

The owner's brief on 12 December was to keep “the idea of improving every turn that Galaxy does” and “the depth that having a shop system had”. On direction, “maintaining direction became exhausting”. Bring one playable choice and a recommendation. A reaction tells us what to explore. It doesn't settle a rule.

## Resume · 13 December

- Owner: Astra on the Windows desktop. Use the Optiplex for bounded checks on a matching copy. The other projects have their own workloads.
- Branch: `experiment/living-grove`
- Playable: `ef6c86db`
- Handoff: [Living Grove](orchestration/grove.md) is the owner's 13 December request to keep pushing on all 14 original criteria while they are busy. Desktop Astra owns `grove-13dec` until 16 December 2026, 15:30 Sydney (+11). Hourly continuations and final wrap-up in this same session. Check the reservation and newer owner messages.
- Next: Give a player a way to rebuild quickly without cycling Discover for resale. Start with the actual choice in the [late shops](design/shop-experiment.md). The fixed spell offers and the Hopper meal are private comparisons. [Recovery copies](orchestration/resume.md) include the Last Standard film turn.
- Proof: Windows launcher and 22 focused checks passed on the playable snapshot. The complete Linux gate passed at `bf9a0102` with the shared replay fix. Windows pointer captures cover the Squire loans on 105, level cost, Gate Warden rematch, two-Hopper replay and the meal trial. [Shop evidence](design/shop-experiment.md) includes the turn 9 rescue, cheap late purchases and an experiment that moved the busywork onto refreshes.
- Pending: No human playtest yet. Plain autoplay used a Keepsake by turn 8 in just 7 of 24 games. The two choices both fired in 19 of 24 shops when deliberately set up. Hoarding remains strong. The Grudge comparison is in the recruit screen only. Speakers and a clean new player's machine still need a try. The shared replay screen now preserves the original events. No regular game rule changes.

Read [why these choices matter](design/judgment.md) and [how to resume](orchestration/resume.md). Replace this short checkpoint as work changes. Keep unfinished changes, active jobs, the last good commit and reproduction instructions accurate.

## Next · How many decisions did I buy?

1. **Make the last shop worth thinking about.** On seed 114 the buyer reached the same fight and gold in nine actions as in 41. On 112 repeated Forages saved the game. Leaving both spell slots alone on refresh cut repetition but also took away comebacks. Try a spell that opens one strong choice across the visible shop. Test who would turn down a refresh to use it, when passing is better, and what the player gives up. Keep Second Shift as the comparison.
2. **Protect what already works.** On 105, turn 13, Shield-bearer can compete with Briar King. You can now see who borrows a Squire's stats during a drag. The bigger mistake was selling Lone Hawthorn. Can the player spot which relationship a swap will break? Keep the glass readable while drawing attention to that one change.
3. **Try feeding a Hopper.** The [private sketch](orchestration/resume.md) makes a different meal win against each opponent. See whether someone can discover a reason to feed it in an ordinary shop. Challenge the easy double use with Gorger and the choice of who spends Compost first with Root. Keep it separate until it earns its place.

Watch for the player noticing a missed opportunity and wanting another try. If a different move draws that reaction, follow it. No individual card or rule here is permanent.

## Parked

New tribes, hero powers, comprehensive balance runs, the four Badger and Overrun decisions, Reserve tuning, a full keyword rewrite, the remaining glass layouts, mobile redesign and rulebook completion can wait. Reopen a specific item if it blocks the current playtest. Keep the [owner's ideas](design/owner-ideas-log.md), [taste examples](design/owner-taste.md) and [rules questions](design/review-queue.md) as references. Old workstreams, assurance boards and council proposals assign no work.

## What runs today

The comparison build is `efdc799c` from 10 December. Five tribes and eight shared units give 104 shop units. Every tier offers five units and two spells, with three ordinary placeholder spells. Gold carries. Slots form a staggered 4–3 board. Draws have fixed weights with no shared pool. Seven recorded opponents play against you. The buy screen uses the new glass shop, the fight room the older layout. The game works end to end. Balance and replay appeal remain open.

[Rulebook v0.11](design/rulebook.md) records decisions and proposals. [Rules code](../src/core/README.md) and [card data](../src/content/) show what ships. The [November build notes](ideation-track-2/README.md) are historical. [Repository handover](orchestration/restart.md) covers branches and recovery.
