# Bramble · 14 December 2026

**The next build should make you want another game.** Play a shop, risk something, discover a way to use your formation differently and see why it worked. The previous v0.11 roadmap is suspended. This page is the one place that sets priorities.

The owner's brief on 12 December was to keep “the idea of improving every turn that Galaxy does” and “the depth that having a shop system had”. On direction, “maintaining direction became exhausting”. Bring one playable choice and a recommendation. A reaction tells us what to explore. It doesn't settle a rule.

## Resume · 14 December

- Owner: Windows desktop Astra. The owner resumed on 14 December. Prioritise how the game sounds and looks during ordinary play. Keep working on balance.
- Branch: `experiment/living-grove`
- Playable: `e55d0d92`
- Handoff: [Living Grove](orchestration/grove.md) holds the 14 original criteria. Desktop run `grove-14dec` owns this branch through 16 December 2026 at 15:30 Sydney. Same hourly and wind-down tasks. Keep the older builds.
- Next: [Play Trade Routes](orchestration/resume.md) for an ordinary game or open **Pass It On.cmd** beside it. Can a Locust get two Mice to win twice? Use the foldable guide or replay either turn with Esc. [Shop study](design/shop-experiment.md) gives away the moves and how often they worked.
- Proof: 86/86 Windows checks and 1,187/1,187 project tests on the Optiplex. Replayed all ten fights of 8768 with sound. Checked swaps and the new challenge at two sizes. In `.copies/grove-chapel`, **Bramble.mp4** and **Before.mp4** replay the same purchases and 111 events with game sound. **Pass It On.mp4** shows the draw. No physical speaker or human playtest yet.
- Pending: No active workers, captures or tests. Before resuming, check for the handoff bundle and matching playtest zip under `backups/bramble/2026-12-14/` on the Optiplex. Keep the reservation active.

Read [why these choices matter](design/judgment.md) and [how to resume](orchestration/resume.md). Replace this short checkpoint as work changes. Keep unfinished changes, active jobs, the last good commit and reproduction instructions accurate.

## Next · What would I do in a fresh game?

1. **Who gets the next gift?** Try 8431 with the guide folded. Hand-me-down says which kind of ally gets Attack. Can I tell who that is before buying or moving? Try showing the current recipients on the table. Let an actual death change the answer. Avoid predicting who will die first. Check the trick on 8441 and fresh fields.
2. **What do I hear when a plan comes together?** Listen to **Pass It On.mp4** from 10 seconds. The heavier contacts help, but the fourth 80 sounds much like the first. Try leaving room for a handoff to sound different from a blow. Compare against The Eighth Plague in **Bramble.mp4** from 13 seconds. Check fast combat, mute, and quieter early fights.
3. **What does that empty slot buy me?** On 8451 the same 3/11 Guard can enter as a 19/27 from hand. Can I see why before fighting? Start with `.copies/grove-gap/README.md`. Swapping now shows the displaced fighter and both sets of numbers. Check who loses power when a hand recruit takes a seat.

[Black Ribbon](design/shop-experiment.md) has a case on 560. On 507, both splitting the pair and taking the triple lost. Leave the offer rate alone. The strongest decisions still come from selected turns. On 8431 a cheap Skirmisher won 93 of the same 96 first fights as the elaborate line. Before changing prices or offers, try a buyer who values the partnership on fresh fields. Compare against selling immediately. See `.copies/grove-bonds/pairs.tsv` for 64 earlier offers. The gaps to an eight are most obvious in opponent variety, how often a mixed build changes direction, the work of shopping late and what a newcomer can see unaided. [Original criteria](orchestration/grove.md) still apply.

## Parked

New tribes, hero powers, comprehensive balance runs, the four Badger and Overrun decisions, Reserve tuning, a full keyword rewrite, the remaining glass layouts, mobile redesign and rulebook completion can wait. Reopen a specific item if it blocks the current playtest. Keep the [owner's ideas](design/owner-ideas-log.md), [taste examples](design/owner-taste.md) and [rules questions](design/review-queue.md) as references. Old workstreams, assurance boards and council proposals assign no work.

## What runs today

The comparison build is `efdc799c` from 10 December. Five tribes and eight shared units give 104 shop units. Every tier offers five units and two spells, with three ordinary placeholder spells. Gold carries. Slots form a staggered 4–3 board. Draws have fixed weights with no shared pool. Seven recorded opponents play against you. In that build the fight room uses the older layout. Today’s practice game keeps the table through the fight and adds guided turns, Keepsakes and replay. Balance and replay appeal remain open.

[Rulebook v0.11](design/rulebook.md) records decisions and proposals. [Rules code](../src/core/README.md) and [card data](../src/content/) show what ships. The [November build notes](ideation-track-2/README.md) are historical. [Repository handover](orchestration/restart.md) covers branches and recovery.
