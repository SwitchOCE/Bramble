# Bramble · 13 December 2026

**The next build should make you want another game.** Play a shop, risk something, discover a way to use your formation differently and see why it worked. The previous v0.11 roadmap is suspended. This page is the one place that sets priorities.

The owner's brief on 12 December was to keep “the idea of improving every turn that Galaxy does” and “the depth that having a shop system had”. On direction, “maintaining direction became exhausting”. Bring one playable choice and a recommendation. A reaction tells us what to explore. It doesn't settle a rule.

## Resume · 13 December

- Owner: Astra on the Windows desktop. Use the Optiplex for bounded checks on a matching copy. The other projects have their own workloads.
- Branch: `experiment/second-shift`
- Playable: `73efc8a5`
- Handoff: The owner asked to “touch base when we've made a significant improvement” across the roadmap. Active interactive work on Second Shift. Astra is leading and integrating. The first group owns the shop economy, a Reserve spell, card redesigns, wording and interface, and playable entry. Animation and independent verification follow as interfaces settle. No scheduled run.
- Next: Bring one reviewable game and an ordinary full run together. Keep the previous [guided build](orchestration/resume.md) as the comparison. Show what changed, what we can demonstrate and what remains a matter of taste.
- Proof: [Focused checks](../tools/shop_trial/README.md) covered both turn 5 sequences, moves in either order, replay and all six earlier shops. Optiplex input checks at 1280×720 covered hovering, dragging, folding the guide, Discover and clearing the guide after the opening. The owner has played the original scenario. The new guide has had automated and visual review.
- Pending: Changes are provisional and local. Check fresh matching opponents, retry, isolation, a competing move and a whole game. No owner decision blocks the experiment.

Read [why these choices matter](design/judgment.md) and [how to resume](orchestration/resume.md). Replace this short checkpoint as work changes. Keep unfinished changes, active jobs, the last good commit and reproduction instructions accurate.

## Next · Make a move worth noticing

1. **Make an unfamiliar purchase tempting.** Try the [Reserve opportunity](design/judgment.md) that follows the first fight. Check whether an ordinary player can spot it before buying. A Guard post can serve two units in succession. The risk is another casualty calling the reservist too early.
2. **Test the choice in an ordinary game.** Check that deploying can be better and that other purchases compete. If the loan plays itself, change its cost or try a different link, such as recovering a sold unit from Compost. Keep the drag and fight telling the same story. The four reminder panels on a busy Guard post still compete for attention.
3. **Revisit the economy.** Once there are more things worth doing, look again at the price of improving now versus investing for later. Test pair hoarding. If runs still converge, try a less common midgame effect that changes which pieces you want. A choice of three or a new use for slot Renown are possibilities. Drop a system that simply assigns a tribe.

Compare changes separately when possible. Carry promising ideas forward provisionally, then challenge them in an ordinary full game. Change the order if evidence points elsewhere. Preserve a way back.

## Playable comparison

Open [Play.cmd](../tools/shop_trial/Play.cmd) and choose **Play turn 5**. The guide on the left follows the move. Press Esc to replay or try another opponent. H switches the board hints and transfer animation. G switches shop glass. **Review fights** lets you inspect both boards and retry a turn. For the earlier economy decision, try **Fixed rewards → Turn 4**.

The [shop experiment](design/shop-experiment.md) found a price for waiting to combine. Fixed rewards are provisional. Two visitors helped the player hunting triples more than the player developing a board. Set them aside. All three versions remain in the trial. The regular game is unchanged.

## Parked

New tribes, hero powers, comprehensive balance runs, the four Badger and Overrun decisions, Reserve tuning, a full keyword rewrite, the remaining glass layouts, mobile redesign and rulebook completion can wait. Reopen a specific item if it blocks the current playtest. Keep the [owner's ideas](design/owner-ideas-log.md), [taste examples](design/owner-taste.md) and [rules questions](design/review-queue.md) as references. Old workstreams, assurance boards and council proposals assign no work.

## What runs today

The comparison build is `efdc799c` from 10 December. Five tribes and eight shared units give 104 shop units. Every tier offers five units and two spells, with three ordinary placeholder spells. Gold carries. Slots form a staggered 4–3 board. Draws have fixed weights with no shared pool. Seven recorded opponents play against you. The buy screen uses the new glass shop, the fight room the older layout. The game works end to end. Balance and replay appeal remain open.

[Rulebook v0.11](design/rulebook.md) records decisions and proposals. [Rules code](../src/core/README.md) and [card data](../src/content/) show what ships. The [November build notes](ideation-track-2/README.md) are historical. [Repository handover](orchestration/restart.md) covers branches and recovery.
