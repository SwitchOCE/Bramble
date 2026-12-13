# Bramble · 13 December 2026

**The next build should make you want another game.** Play a shop, risk something, discover a way to use your formation differently and see why it worked. The previous v0.11 roadmap is suspended. This page is the one place that sets priorities.

The owner's brief on 12 December was to keep “the idea of improving every turn that Galaxy does” and “the depth that having a shop system had”. On direction, “maintaining direction became exhausting”. Bring one playable choice and a recommendation. A reaction tells us what to explore. It doesn't settle a rule.

## Resume · 13 December

- Owner: Astra on the Windows desktop. Use the Optiplex for bounded checks on a matching copy. The other projects have their own workloads.
- Branch: `experiment/living-grove`
- Playable: `5729afc2`
- Handoff: [Living Grove](orchestration/grove.md) is the owner's 13 December request to keep pushing on all 14 original criteria while they are busy. Desktop Astra owns `grove-13dec` until 16 December 2026, 15:30 Sydney (+11). Hourly continuations and final wrap-up in this same session. Check the reservation and newer owner messages.
- Next: [Play New Rivals](orchestration/resume.md) on Windows. Choose **Play** or **Practice → Play Past the Guard**. Test whether an early Guard that grows on every attack crowds out the more interesting reserve choice. Try the opposite on another field before changing it.
- Proof: Clean Windows build, 428 matching imports, 67 practice checks, three older challenges and lint and formatting for 30 practice scripts passed. Reviewed 183, 607 and late Discover at 1280×720. The Optiplex passed all steps including 1,181 tests on `7e17768e` with a longer timeout on one low-priority core. Later changes are practice and documentation only.
- Pending: At 22:26 Sydney the packaged game is ready. Two private desktop studies on 607 and 524 are finishing. Check jobs before continuing. No new human playtest or speaker check.

Read [why these choices matter](design/judgment.md) and [how to resume](orchestration/resume.md). Replace this short checkpoint as work changes. Keep unfinished changes, active jobs, the last good commit and reproduction instructions accurate.

## Next · What would I do in a fresh game?

1. **Will I ever pass up Gate Warden?** The [six-gold swap](design/shop-experiment.md) on 607 makes a starter useful in hand and saves the price of a spell. It also competes with a cheaper Guard that can grow to 26/80 by turn 8. Keep the joy of watching a wall grow. Find a visible reason to risk breaking one up.
2. **What will this find do for me?** The new Discover shows the formation while picking. On 112, Holly Knight says +1 per three in Compost. The player has 18. The reminder reads the rate as the damage. See `.copies/grove-options/FOCUS.md` for a private comparison showing +6 on the two actual recipients. Keep the rules query and replace the duplicate panel. Check unrelated long cards too. On 766, try buying the cheap triple before casting Graft.
3. **Can I follow the first attack?** On 183 the same purchase can deal 8 or cost 8. An independent reader favoured the bigger green number on the right. Four panes now show attack order during the swap. In the [film](orchestration/resume.md) the Lancer flies past both Guards. Try carrying the same glass into the actual strike without the caption. Keep the uncertainty about targets.

[Black Ribbon](design/shop-experiment.md) has a case on 560. On 507, both splitting the pair and taking the triple lost. Leave the offer rate alone. The strongest decisions still come from selected turns. The gaps to an eight are most obvious in opponent variety, how often a mixed build changes direction, the work of shopping late and what a newcomer can see unaided. [Original criteria](orchestration/grove.md) still apply.

## Parked

New tribes, hero powers, comprehensive balance runs, the four Badger and Overrun decisions, Reserve tuning, a full keyword rewrite, the remaining glass layouts, mobile redesign and rulebook completion can wait. Reopen a specific item if it blocks the current playtest. Keep the [owner's ideas](design/owner-ideas-log.md), [taste examples](design/owner-taste.md) and [rules questions](design/review-queue.md) as references. Old workstreams, assurance boards and council proposals assign no work.

## What runs today

The comparison build is `efdc799c` from 10 December. Five tribes and eight shared units give 104 shop units. Every tier offers five units and two spells, with three ordinary placeholder spells. Gold carries. Slots form a staggered 4–3 board. Draws have fixed weights with no shared pool. Seven recorded opponents play against you. In that build the fight room uses the older layout. Today’s practice game keeps the table through the fight and adds guided turns, Keepsakes and replay. Balance and replay appeal remain open.

[Rulebook v0.11](design/rulebook.md) records decisions and proposals. [Rules code](../src/core/README.md) and [card data](../src/content/) show what ships. The [November build notes](ideation-track-2/README.md) are historical. [Repository handover](orchestration/restart.md) covers branches and recovery.
