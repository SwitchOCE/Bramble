# Bramble · 13 December 2026

**The next build should make you want another game.** Play a shop, risk something, discover a way to use your formation differently and see why it worked. The previous v0.11 roadmap is suspended. This page is the one place that sets priorities.

The owner's brief on 12 December was to keep “the idea of improving every turn that Galaxy does” and “the depth that having a shop system had”. On direction, “maintaining direction became exhausting”. Bring one playable choice and a recommendation. A reaction tells us what to explore. It doesn't settle a rule.

## Resume · 13 December

- Owner: Astra on the Windows desktop. Use the Optiplex for bounded checks on a matching copy. The other projects have their own workloads.
- Branch: `experiment/living-grove`
- Playable: `a58a2af1`
- Handoff: [Living Grove](orchestration/grove.md) is the owner's 13 December request to keep pushing on all 14 original criteria while they are busy. Desktop Astra owns `grove-13dec` until 16 December 2026, 15:30 Sydney (+11). Hourly continuations and final wrap-up in this same session. Check the reservation and newer owner messages.
- Next: Check whether the rivals can use the same turn 5 choice. Chances owns their formation, Afterglow the last meeting shortcut, Glazier the turn 5 counterexample, Reel the Swarm Horn clip. Lead owns integration and evidence. [Recovery](orchestration/resume.md) has the build paths.
- Proof: Windows tested a full game, both turn 7 starts, turn 5 choice and retries, pinned and rotating fields, both new card interactions and the late shop. Optiplex rendered turn 5 with two predicted Hoppers and both arrivals, a live retry and all three combat cues. See [judgment](design/judgment.md) and [shop evidence](design/shop-experiment.md).
- Pending: No human verdict yet. Too few offers had two obvious routes. Opponents leave Keepsakes idle, fresh starts take seconds, pairs can still beat buying now. No changes to the regular game, public branches or player history.

Read [why these choices matter](design/judgment.md) and [how to resume](orchestration/resume.md). Replace this short checkpoint as work changes. Keep unfinished changes, active jobs, the last good commit and reproduction instructions accurate.

## Next · Would I have spotted that myself?

1. **Find the first unscripted pivot.** Which unit did you nearly pass before something else in the shop made you want it? Try the other move in **Review fights → Retry turn**. If a combination only makes sense with a guide, improve what the shop and board reveal before adding another system.
2. **Give a late purchase a job.** The post is a promising place for a second occupant. Find an equally concrete reason for a Badger or Briar board to change who it wants. Compare against a strong ordinary buy and a level. Keep the twist scarce enough to surprise.
3. **Follow the money.** Look at the first turn a real player gives up a purchase for a discount, a third copy or a level. Does the next shop repay the risk? Hoarding got stronger with both guaranteed offers we tried. Keep those out. Revisit the price if saving for the future becomes automatic.

Watch for the player noticing a missed opportunity and wanting another try. If a different move draws that reaction, follow it. No individual card or rule here is permanent.

## Parked

New tribes, hero powers, comprehensive balance runs, the four Badger and Overrun decisions, Reserve tuning, a full keyword rewrite, the remaining glass layouts, mobile redesign and rulebook completion can wait. Reopen a specific item if it blocks the current playtest. Keep the [owner's ideas](design/owner-ideas-log.md), [taste examples](design/owner-taste.md) and [rules questions](design/review-queue.md) as references. Old workstreams, assurance boards and council proposals assign no work.

## What runs today

The comparison build is `efdc799c` from 10 December. Five tribes and eight shared units give 104 shop units. Every tier offers five units and two spells, with three ordinary placeholder spells. Gold carries. Slots form a staggered 4–3 board. Draws have fixed weights with no shared pool. Seven recorded opponents play against you. The buy screen uses the new glass shop, the fight room the older layout. The game works end to end. Balance and replay appeal remain open.

[Rulebook v0.11](design/rulebook.md) records decisions and proposals. [Rules code](../src/core/README.md) and [card data](../src/content/) show what ships. The [November build notes](ideation-track-2/README.md) are historical. [Repository handover](orchestration/restart.md) covers branches and recovery.
