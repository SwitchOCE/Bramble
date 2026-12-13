# Bramble · 13 December 2026

**The next build should make you want another game.** Play a shop, risk something, discover a way to use your formation differently and see why it worked. The previous v0.11 roadmap is suspended. This page is the one place that sets priorities.

The owner's brief on 12 December was to keep “the idea of improving every turn that Galaxy does” and “the depth that having a shop system had”. On direction, “maintaining direction became exhausting”. Bring one playable choice and a recommendation. A reaction tells us what to explore. It doesn't settle a rule.

## Resume · 13 December

- Owner: Astra on the Windows desktop. Use the Optiplex for bounded checks on a matching copy. The other projects have their own workloads.
- Branch: `experiment/living-grove`
- Playable: `112a395b`
- Handoff: [Living Grove](orchestration/grove.md) is the owner's 13 December request to keep pushing on all 14 original criteria while they are busy. Desktop Astra owns `grove-13dec` until 16 December 2026, 15:30 Sydney (+11). Hourly continuations and final wrap-up in this same session. Check the reservation and newer owner messages.
- Next: Active at 22:13 Sydney. Keep [Last Three](orchestration/resume.md) playable while packaging [Past the Guard](design/shop-experiment.md). Fix the practice display changing on opening an old fight and check all three challenge launchers again.
- Proof: The Windows launcher, clean rebuild, 56 practice checks, three challenge launchers and lint and formatting for 29 scripts passed. Reviewed the final two challenges at 1280×720. The Linux gate passed on `1dee3f38` after rerunning the 1,180 serial tests with a longer timeout on one low-priority core. Later changes are practice and documentation only.
- Pending: First Windows suite in `.copies/grove-lantern` and low priority Optiplex Linux check on CPU 0, `code/Bramble/.copies/lantern-13-7e17768e`. The film is complete. Check the review_path fix and private studies of Sortie, Discover and 607 before resuming. No new human playtest or speaker check.

Read [why these choices matter](design/judgment.md) and [how to resume](orchestration/resume.md). Replace this short checkpoint as work changes. Keep unfinished changes, active jobs, the last good commit and reproduction instructions accurate.

## Next · What would I do in a fresh game?

1. **Can I read my own formation?** The same purchase on 183 can deal 8 or cost 8. An independent reader favoured the bigger green number on the right. Show why the fighter on the left could matter before anyone attacks. Keep the uncertainty about targets.
2. **Make benching someone tempting.** The [six-gold swap](design/shop-experiment.md) on 607 can make a starter worth more in hand and save the price of a spell. Make that visible during the swap. See whether it pays to keep that reserve into the next shops. Find a comparable reason to break up a strong board in ordinary games with other Keepsakes.
3. **Make late gold earn its place.** A cheaper resale made an empty search more expensive. The new Discover shows the formation while picking. Show which card changes the plan. On 112 look at the leftmost Briar. On 766 try buying the cheap triple before casting Graft. Look for a way to preserve those pivots while making a low-value search easier to pass up.

[Black Ribbon](design/shop-experiment.md) has a case on 560. On 507, both splitting the pair and taking the triple lost. Leave the offer rate alone. The strongest decisions still come from selected turns. The gaps to an eight are most obvious in opponent variety, how often a mixed build changes direction, the work of shopping late and what a newcomer can see unaided. [Original criteria](orchestration/grove.md) still apply.

## Parked

New tribes, hero powers, comprehensive balance runs, the four Badger and Overrun decisions, Reserve tuning, a full keyword rewrite, the remaining glass layouts, mobile redesign and rulebook completion can wait. Reopen a specific item if it blocks the current playtest. Keep the [owner's ideas](design/owner-ideas-log.md), [taste examples](design/owner-taste.md) and [rules questions](design/review-queue.md) as references. Old workstreams, assurance boards and council proposals assign no work.

## What runs today

The comparison build is `efdc799c` from 10 December. Five tribes and eight shared units give 104 shop units. Every tier offers five units and two spells, with three ordinary placeholder spells. Gold carries. Slots form a staggered 4–3 board. Draws have fixed weights with no shared pool. Seven recorded opponents play against you. In that build the fight room uses the older layout. Today’s practice game keeps the table through the fight and adds guided turns, Keepsakes and replay. Balance and replay appeal remain open.

[Rulebook v0.11](design/rulebook.md) records decisions and proposals. [Rules code](../src/core/README.md) and [card data](../src/content/) show what ships. The [November build notes](ideation-track-2/README.md) are historical. [Repository handover](orchestration/restart.md) covers branches and recovery.
