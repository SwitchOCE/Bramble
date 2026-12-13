# Bramble · 13 December 2026

**The next build should make you want another game.** Play a shop, risk something, discover a way to use your formation differently and see why it worked. The previous v0.11 roadmap is suspended. This page is the one place that sets priorities.

The owner's brief on 12 December was to keep “the idea of improving every turn that Galaxy does” and “the depth that having a shop system had”. On direction, “maintaining direction became exhausting”. Bring one playable choice and a recommendation. A reaction tells us what to explore. It doesn't settle a rule.

## Resume · 13 December

- Owner: Astra on the Windows desktop. Use the Optiplex for bounded checks on a matching copy. The other projects have their own workloads.
- Branch: `experiment/living-grove`
- Playable: `5729afc2`
- Handoff: [Living Grove](orchestration/grove.md) is the owner's 13 December request to keep pushing on all 14 original criteria while they are busy. Desktop Astra owns `grove-13dec` until 16 December 2026, 15:30 Sydney (+11). Hourly continuations and final wrap-up in this same session. Check the reservation and newer owner messages.
- Next: [Play New Rivals](orchestration/resume.md) on Windows. Choose **Play** or **Practice → Play Past the Guard**. Follow the [turn 5 purchases](design/shop-experiment.md) into the next three shops. A Guard and a pair of Locusts can each buy two consecutive levels and a free turn. What offer would make you interrupt that climb?
- Proof: Clean Windows build, 428 matching imports, 67 practice checks, three older challenges and lint and formatting for 30 practice scripts passed. Reviewed 183, 607 and late Discover at 1280×720. The Optiplex passed all steps including 1,181 tests on `7e17768e` with a longer timeout on one low-priority core. Later changes are practice and documentation only.
- Pending: At 22:51 Sydney Astra is testing whether a second, visible purchase can change a levelling turn. Keep the last good launcher above. Trail owns the opt-in shop and 192 study, climb the matched games, flightline the marked offer and film, choice the Discover and triple previews, second_guard the scout and real-input checks. Lead owns One Bad Apple, packaging in `.copies/grove-market` and a serial check on Optiplex core 0 in `market-13-<commit>`. All edits are on this branch. Inspect jobs and diffs on interruption. No human playtest or speaker check.

Read [why these choices matter](design/judgment.md) and [how to resume](orchestration/resume.md). Replace this short checkpoint as work changes. Keep unfinished changes, active jobs, the last good commit and reproduction instructions accurate.

## Next · What would I do in a fresh game?

1. **When should I break up a strong board?** On 607 a 4-gold Guard beat our 6-gold reserve play. The reserve line needed two exact purchases to rescue it on 8. On 524 two cheap Locusts could win without the Warden. Compare normal play against a two-level sprint across fresh fields. Try one shop or spell change that gives the player a reason to spend on the way up. Keep the six-starter rebuild on 112 and the cheap wins as counterexamples.
2. **Can the scout make me leave a gap?** On 524, benching one Knight on turn 6 stops the rival’s Fury from killing our Warden. Putting a Squire there works too. Can the player see the risk before committing? Use only the last fight. See `.copies/grove-524` and `.copies/grove-tomorrow` for exact inputs. On 183 the new attack-order panes changed an independent reader’s first choice. Try carrying the same glass into the Lancer’s actual strike.
3. **What will this find do for me?** On 112, Holly Knight says +1 per three in Compost. The player has 18. The reminder reads the rate as the damage. See `.copies/grove-options/FOCUS.md` for a private comparison showing +6 on the two recipients. Keep the rules query and replace the duplicate panel. In the pair sketch name the inspected unit and outline its twin. The two Air Marshals on 114 have different buffs.

[Black Ribbon](design/shop-experiment.md) has a case on 560. On 507, both splitting the pair and taking the triple lost. Leave the offer rate alone. The strongest decisions still come from selected turns. The gaps to an eight are most obvious in opponent variety, how often a mixed build changes direction, the work of shopping late and what a newcomer can see unaided. [Original criteria](orchestration/grove.md) still apply.

## Parked

New tribes, hero powers, comprehensive balance runs, the four Badger and Overrun decisions, Reserve tuning, a full keyword rewrite, the remaining glass layouts, mobile redesign and rulebook completion can wait. Reopen a specific item if it blocks the current playtest. Keep the [owner's ideas](design/owner-ideas-log.md), [taste examples](design/owner-taste.md) and [rules questions](design/review-queue.md) as references. Old workstreams, assurance boards and council proposals assign no work.

## What runs today

The comparison build is `efdc799c` from 10 December. Five tribes and eight shared units give 104 shop units. Every tier offers five units and two spells, with three ordinary placeholder spells. Gold carries. Slots form a staggered 4–3 board. Draws have fixed weights with no shared pool. Seven recorded opponents play against you. In that build the fight room uses the older layout. Today’s practice game keeps the table through the fight and adds guided turns, Keepsakes and replay. Balance and replay appeal remain open.

[Rulebook v0.11](design/rulebook.md) records decisions and proposals. [Rules code](../src/core/README.md) and [card data](../src/content/) show what ships. The [November build notes](ideation-track-2/README.md) are historical. [Repository handover](orchestration/restart.md) covers branches and recovery.
