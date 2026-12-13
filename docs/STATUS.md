# Bramble · 13 December 2026

**The next build should make you want another game.** Play a shop, risk something, discover a way to use your formation differently and see why it worked. The previous v0.11 roadmap is suspended. This page is the one place that sets priorities.

The owner's brief on 12 December was to keep “the idea of improving every turn that Galaxy does” and “the depth that having a shop system had”. On direction, “maintaining direction became exhausting”. Bring one playable choice and a recommendation. A reaction tells us what to explore. It doesn't settle a rule.

## Resume · 13 December

- Owner: Astra on the Windows desktop. Use the Optiplex for bounded checks on a matching copy. The other projects have their own workloads.
- Branch: `experiment/living-grove`
- Playable: `3f8355e1`
- Handoff: [Living Grove](orchestration/grove.md) is the owner's 13 December request to keep pushing on all 14 original criteria while they are busy. Desktop Astra owns `grove-13dec` until 16 December 2026, 15:30 Sydney (+11). Hourly continuations and final wrap-up in this same session. Check the reservation and newer owner messages.
- Next: Open [One Health](orchestration/resume.md) or Practice → Play Eight Attack. The optional rival, Guard shapes, live drag totals, fight numbers and scout are integrated. Desktop Astra is testing the price of breaking a pair in private copies. On interruption check ribbon_turn (grove-ribbon-cost and grove-aunt) and ribbon_price (grove-ribbon-price). No tracked code in flight.
- Proof: Windows launcher, two clean rebuilds, 41 practice checks, three challenge launchers and lint and formatting of 17 scripts passed. Inspected 1280×720 play from opening through Results retry and both sides of One Health. Linux last passed at `bf9a0102`. Since then only practice and documentation changed.
- Pending: No human playtest or speaker check. One first import printed a Unicode error. All 428 imported files matched the previous snapshot and both fresh builds byte for byte. The larger questions are strategic variety, hoarding and what beginners can read in time. No regular game rule changes.

Read [why these choices matter](design/judgment.md) and [how to resume](orchestration/resume.md). Replace this short checkpoint as work changes. Keep unfinished changes, active jobs, the last good commit and reproduction instructions accurate.

## Next · When would I do the opposite?

1. **Make a sale worth a gamble.** [Black Ribbon](design/judgment.md) can turn a pair into an answer to a specific enemy. On 152 the triple wins too. Try a shop where the sale pays for a level or a unit you’d have to leave behind. Look for a reason to risk the reward instead.
2. **Put pressure on banking.** The reserve rival changes which ally you protect in One Health. The player can still win without spending any of their 27 gold. Find an ordinary run where scouting changes a purchase. Test it against other opponents and the original field. Keep `--understudy` optional while Territorial leads so often. See [shop evidence](design/shop-experiment.md).
3. **Help players see the cost.** In the turn 8 shop after Eight Attack, the left side says “You dealt 2 damage” from turn 1 while the right reports 8 from turn 7. Make the time and opponent clear. Check that a first-time player can follow a reserve’s arrival and tell it from a Root return at normal speed.

Watch for the player noticing a missed opportunity and wanting another try. If a different move draws that reaction, follow it. No individual card or rule here is permanent.

## Parked

New tribes, hero powers, comprehensive balance runs, the four Badger and Overrun decisions, Reserve tuning, a full keyword rewrite, the remaining glass layouts, mobile redesign and rulebook completion can wait. Reopen a specific item if it blocks the current playtest. Keep the [owner's ideas](design/owner-ideas-log.md), [taste examples](design/owner-taste.md) and [rules questions](design/review-queue.md) as references. Old workstreams, assurance boards and council proposals assign no work.

## What runs today

The comparison build is `efdc799c` from 10 December. Five tribes and eight shared units give 104 shop units. Every tier offers five units and two spells, with three ordinary placeholder spells. Gold carries. Slots form a staggered 4–3 board. Draws have fixed weights with no shared pool. Seven recorded opponents play against you. In that build the fight room uses the older layout. Today’s practice game keeps the table through the fight and adds guided turns, Keepsakes and replay. Balance and replay appeal remain open.

[Rulebook v0.11](design/rulebook.md) records decisions and proposals. [Rules code](../src/core/README.md) and [card data](../src/content/) show what ships. The [November build notes](ideation-track-2/README.md) are historical. [Repository handover](orchestration/restart.md) covers branches and recovery.
