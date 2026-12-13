# Bramble · 13 December 2026

**The next build should make you want another game.** Play a shop, risk something, discover a way to use your formation differently and see why it worked. The previous v0.11 roadmap is suspended. This page is the one place that sets priorities.

The owner's brief on 12 December was to keep “the idea of improving every turn that Galaxy does” and “the depth that having a shop system had”. On direction, “maintaining direction became exhausting”. Bring one playable choice and a recommendation. A reaction tells us what to explore. It doesn't settle a rule.

## Resume · 13 December

- Owner: Windows desktop Astra. Paused for the night at the owner's request. Check for a new instruction before starting work.
- Branch: `experiment/living-grove`
- Playable: `ad5f5581`
- Handoff: [Living Grove](orchestration/grove.md) holds the 14 original criteria. The `grove-13dec` wakeups are both disabled. No automatic restart. The original limit was 16 December 2026 at 15:30 Sydney. Keep the older builds.
- Next: [Play Trade Routes](orchestration/resume.md) on Windows. Choose **Practice → Play One Bad Apple**. Can you win twice, reach tier 5 and keep 10 gold? **Play** starts a fresh game. The owner wants the economy to get particular attention. [Shop study](design/shop-experiment.md) has the evidence and spoilers.
- Proof: Windows clean build, 428 matching imports, 81 practice checks, three older launchers and lint and formatting on 22 scripts passed. Verified the Overrun preview from both directions and played three winning lines with scripted input at 1280×720 and 1440×810. Optiplex passed the whole check on `93114f09`, including 1,181 tests. Later edits touch practice presentation, checks and docs. See `.copies/grove-market/RESTORE.md`.
- Pending: No active playtests or workers. The 8425 follow-up is unrun. The scout test now verifies audio release after a shutdown warning in the earlier package. No human playtest of Trade Routes or speaker check yet.

Read [why these choices matter](design/judgment.md) and [how to resume](orchestration/resume.md). Replace this short checkpoint as work changes. Keep unfinished changes, active jobs, the last good commit and reproduction instructions accurate.

## Next · What would I do in a fresh game?

1. **What would I buy instead of tier 6?** Keep prices for now. In 8425 the faster climb sees the very same turn 9 shop as the eventual winner, spends 24 of 25 on a level and finishes sixth. Try Herald into the Major instead. Can the slower player still win without either? See `.copies/grove-climb/TIER6.md` and `MAJOR_UNRUN.md`. Those follow-up inputs are untested. Keep a cheap answer in the comparison.
2. **Why keep the first recruit?** On 32 fresh fields the second purchase mattered more than the first. Selling to open a slot can be clever. Selling on sight every time is tedious. Try one change to a narrow payoff so an unexpected partner could make you keep both. Look at the 64 offers in `.copies/grove-bonds/pairs.tsv` and challenge the idea against ordinary shops and a buyer who values the interaction. Leave the new shop optional.
3. **What does that empty slot buy me?** On 8451 the same 3/11 Guard can enter as a 19/27 from hand. Can I see why before fighting? Start with `.copies/grove-gap/README.md`. The Overrun cue on 192 makes the winning swap legible, but picking up the Bearer still hides the Raider under it. Try showing the displaced fighter in its new place while dragging. Keep the board quiet when nothing changes.

[Black Ribbon](design/shop-experiment.md) has a case on 560. On 507, both splitting the pair and taking the triple lost. Leave the offer rate alone. The strongest decisions still come from selected turns. The gaps to an eight are most obvious in opponent variety, how often a mixed build changes direction, the work of shopping late and what a newcomer can see unaided. [Original criteria](orchestration/grove.md) still apply.

## Parked

New tribes, hero powers, comprehensive balance runs, the four Badger and Overrun decisions, Reserve tuning, a full keyword rewrite, the remaining glass layouts, mobile redesign and rulebook completion can wait. Reopen a specific item if it blocks the current playtest. Keep the [owner's ideas](design/owner-ideas-log.md), [taste examples](design/owner-taste.md) and [rules questions](design/review-queue.md) as references. Old workstreams, assurance boards and council proposals assign no work.

## What runs today

The comparison build is `efdc799c` from 10 December. Five tribes and eight shared units give 104 shop units. Every tier offers five units and two spells, with three ordinary placeholder spells. Gold carries. Slots form a staggered 4–3 board. Draws have fixed weights with no shared pool. Seven recorded opponents play against you. In that build the fight room uses the older layout. Today’s practice game keeps the table through the fight and adds guided turns, Keepsakes and replay. Balance and replay appeal remain open.

[Rulebook v0.11](design/rulebook.md) records decisions and proposals. [Rules code](../src/core/README.md) and [card data](../src/content/) show what ships. The [November build notes](ideation-track-2/README.md) are historical. [Repository handover](orchestration/restart.md) covers branches and recovery.
