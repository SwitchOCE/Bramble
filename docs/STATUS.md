# Bramble · 13 December 2026

**The next build should make you want another game.** Play a shop, risk something, discover a way to use your formation differently and see why it worked. The previous v0.11 roadmap is suspended. This page is the one place that sets priorities.

The owner's brief on 12 December was to keep “the idea of improving every turn that Galaxy does” and “the depth that having a shop system had”. On direction, “maintaining direction became exhausting”. Bring one playable choice and a recommendation. A reaction tells us what to explore. It doesn't settle a rule.

## Resume · 13 December

- Owner: Astra on the Windows desktop. Use the Optiplex for bounded checks on a matching copy. The other projects have their own workloads.
- Branch: `experiment/living-grove`
- Playable: `112a395b`
- Handoff: [Living Grove](orchestration/grove.md) is the owner's 13 December request to keep pushing on all 14 original criteria while they are busy. Desktop Astra owns `grove-13dec` until 16 December 2026, 15:30 Sydney (+11). Hourly continuations and final wrap-up in this same session. Check the reservation and newer owner messages.
- Next: Active at 21:59 Sydney. Keep [Last Three](orchestration/resume.md) playable. Candidate `a9e43436` adds a second rival and pre-choice scouting. Test the two rivals together on 183. See [Past the Guard](design/shop-experiment.md).
- Proof: The Windows launcher, clean rebuild, 56 practice checks, three challenge launchers and lint and formatting for 29 scripts passed. Reviewed the final two challenges at 1280×720. The Linux gate passed on `1dee3f38` after rerunning the 1,180 serial tests with a longer timeout on one low-priority core. Later changes are practice and documentation only.
- Pending: Live work includes the new Practice turn (flank), Discover (choice), returning Guards (before), a private film (flypast) and 607 (second_life). Verify jobs and edits before resuming. Desktop staging in `.copies/grove-lantern`. Wait until 22:10 Sydney for the low-priority Linux check on CPU 0. No new human playtest or speaker check.

Read [why these choices matter](design/judgment.md) and [how to resume](orchestration/resume.md). Replace this short checkpoint as work changes. Keep unfinished changes, active jobs, the last good commit and reproduction instructions accurate.

## Next · What would I do in a fresh game?

1. **Show the clue when it can change a buy.** Last Three gives the left panel to a turn 3 result. A lone Guard took six attacks last turn. That clue is hidden behind a portrait. I prefer the private sketch in `.copies/grove-current-rival/runs/study/shots/02-recent.png` with the earlier fight still one click away. Check it against other rivals, first meetings and the cases where our last encounter matters more. Try `.copies/grove-before-choice/` for scouting before picking a Keepsake. Both sketches are separate from the playable build.
2. **Give the opponent a plan I can disrupt.** An Adder can beat a huge Guard, but on the ordinary field that same shop meets a ghost. Give a second rival a recognisable plan that asks a different question from the reserve rival. Compare how often the scout actually changes a buy. Keep a field to play against where the same answer fails.
3. **Make late gold earn its place.** Selling one Mouse a turn earlier can open a new shop or feed a Gorger twice. It matters which card you buy, where you put it and what you sell first. Look for more of these choices in ordinary games. Keep the late rebuild from 112 while cutting the empty actions on 114. Revisit Graft alongside that test.

[Black Ribbon](design/shop-experiment.md) has a case on 560. On 507, both splitting the pair and taking the triple lost. Leave the offer rate alone. The strongest decisions still come from selected turns. The gaps to an eight are most obvious in opponent variety, how often a mixed build changes direction, the work of shopping late and what a newcomer can see unaided. [Original criteria](orchestration/grove.md) still apply.

## Parked

New tribes, hero powers, comprehensive balance runs, the four Badger and Overrun decisions, Reserve tuning, a full keyword rewrite, the remaining glass layouts, mobile redesign and rulebook completion can wait. Reopen a specific item if it blocks the current playtest. Keep the [owner's ideas](design/owner-ideas-log.md), [taste examples](design/owner-taste.md) and [rules questions](design/review-queue.md) as references. Old workstreams, assurance boards and council proposals assign no work.

## What runs today

The comparison build is `efdc799c` from 10 December. Five tribes and eight shared units give 104 shop units. Every tier offers five units and two spells, with three ordinary placeholder spells. Gold carries. Slots form a staggered 4–3 board. Draws have fixed weights with no shared pool. Seven recorded opponents play against you. In that build the fight room uses the older layout. Today’s practice game keeps the table through the fight and adds guided turns, Keepsakes and replay. Balance and replay appeal remain open.

[Rulebook v0.11](design/rulebook.md) records decisions and proposals. [Rules code](../src/core/README.md) and [card data](../src/content/) show what ships. The [November build notes](ideation-track-2/README.md) are historical. [Repository handover](orchestration/restart.md) covers branches and recovery.
