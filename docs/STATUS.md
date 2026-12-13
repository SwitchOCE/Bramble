# Bramble · 13 December 2026

**The next build should make you want another game.** Play a shop, risk something, discover a way to use your formation differently and see why it worked. The previous v0.11 roadmap is suspended. This page is the one place that sets priorities.

The owner's brief on 12 December was to keep “the idea of improving every turn that Galaxy does” and “the depth that having a shop system had”. On direction, “maintaining direction became exhausting”. Bring one playable choice and a recommendation. A reaction tells us what to explore. It doesn't settle a rule.

## Resume · 13 December

- Owner: Astra on the Windows desktop. Use the Optiplex for bounded checks on a matching copy. The other projects have their own workloads.
- Branch: `experiment/living-grove`
- Playable: `d6894fd8`
- Handoff: [Living Grove](orchestration/grove.md) is the owner's 13 December request to keep pushing on all 14 original criteria while they are busy. Desktop Astra owns `grove-13dec` until 16 December 2026, 15:30 Sydney (+11). Hourly continuations and final wrap-up in this same session. Check the reservation and newer owner messages.
- Next: Preserve the late comeback without 40 shop actions. Test the private spell shelf, then review the Shield-bearer placement preview against the real turn 13 shop. [Recovery copies](orchestration/resume.md) include the Last Standard film turn and the separate Hopper experiment.
- Proof: The Windows launcher and 21 of 22 checks passed at `b2667764`. A test quit during a shop sound. The corrected test and both audio checks passed at `d6894fd8`. The complete Linux gate passed at `bf9a0102` with the shared replay fix. Windows captures cover the level cost, Gate Warden rematch, two-Hopper replay and separate meal trial. [Shop evidence](design/shop-experiment.md) includes a turn 9 rescue and the opposite play.
- Pending: No human playtest yet. Plain autoplay used a Keepsake by turn 8 in just 7 of 24 games. The two choices both fired in 19 of 24 shops when deliberately set up. Hoarding remains strong. The Grudge comparison is in the recruit screen only. Speakers and a clean new player's machine still need a try. The shared replay screen now preserves the original events. No regular game rule changes.

Read [why these choices matter](design/judgment.md) and [how to resume](orchestration/resume.md). Replace this short checkpoint as work changes. Keep unfinished changes, active jobs, the last good commit and reproduction instructions accurate.

## Next · How many decisions did I buy?

1. **Make the last shop worth thinking about.** On seed 114, the scripted buyer needed 41 actions to arrive at the same fight and gold it could reach in nine. On 112, repeated Forages saved the game. Keep a way to reinvent the board in a hurry. Try leaving the two spell offers alone when refreshing units. If extra gold just buys more refreshes, change the spells themselves. Give the player a reason to act on a card already on display.
2. **Protect what already works.** On 105, turn 13, the cheap Shield-bearer can compete with Briar King. The bigger mistake was selling Lone Hawthorn. Can the player see what will be lost before a swap? Use [the actual shops](design/shop-experiment.md). A slot that looks better by raw numbers can break a plan.
3. **Try feeding a Hopper.** The [private sketch](orchestration/resume.md) makes a different meal win against each opponent. See whether someone can discover a reason to feed it in an ordinary shop. Challenge the easy double use with Gorger and the choice of who spends Compost first with Root. Keep it separate until it earns its place.

Watch for the player noticing a missed opportunity and wanting another try. If a different move draws that reaction, follow it. No individual card or rule here is permanent.

## Parked

New tribes, hero powers, comprehensive balance runs, the four Badger and Overrun decisions, Reserve tuning, a full keyword rewrite, the remaining glass layouts, mobile redesign and rulebook completion can wait. Reopen a specific item if it blocks the current playtest. Keep the [owner's ideas](design/owner-ideas-log.md), [taste examples](design/owner-taste.md) and [rules questions](design/review-queue.md) as references. Old workstreams, assurance boards and council proposals assign no work.

## What runs today

The comparison build is `efdc799c` from 10 December. Five tribes and eight shared units give 104 shop units. Every tier offers five units and two spells, with three ordinary placeholder spells. Gold carries. Slots form a staggered 4–3 board. Draws have fixed weights with no shared pool. Seven recorded opponents play against you. The buy screen uses the new glass shop, the fight room the older layout. The game works end to end. Balance and replay appeal remain open.

[Rulebook v0.11](design/rulebook.md) records decisions and proposals. [Rules code](../src/core/README.md) and [card data](../src/content/) show what ships. The [November build notes](ideation-track-2/README.md) are historical. [Repository handover](orchestration/restart.md) covers branches and recovery.
