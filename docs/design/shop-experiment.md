# What did I give up to buy this?

First desktop experiment · playable locally 12 December · no rule adopted

**Turn two.** You bought a pair for four gold. One carried over, seven came in. There's a third copy in the shop. It costs two. A level costs seven. You have eight. You can sell, but you'll break the pair. Take the triple now, keep it for later, or level and freeze the shop? Next turn, what could make you wish you'd chosen differently?

Play that position with plain units first. Then try two pairs later, with another piece you could sell. A strong player finding a clever sale is a good outcome. Always making the same sale is a warning.

In the current pool, 65.6% of fresh tier-one shops contain a duplicate. At tier six, 61.3% of fresh shops have no tier-six unit. Those are different problems. The first makes it easy to start a plan. The second makes it hard to finish one. The figures assume five independent draws with the full pool. The first uses 11 equally likely units. The second uses 112 of 1,202 total weight for tier six.

## 13 December · Pay for progress

[Second Shift](../../tools/shop_trial/README.md) rewards fielding a purchase. Waiting alone earns nothing. Buying a third copy still fixes the reward when the triple forms. These are provisional rules. See [why a tier 1 buy earns less](judgment.md).

On seeds 101–108 the board-first line scored 95%, 64% and 37% against levels-first on turns 4, 8 and 11. That's an interesting reversal. Does the early lead buy enough time to change plans? Across the two late checks it scored 66% against pairs-first, up from 50% with fixed rewards. Hoarding still beat taking thirds on five starts. Four of those eight hoarding runs had already taken lethal by turn 11. These comparisons include the changed cards. The simple policies ignore Second Shift, so they say little about the price of the spell.

Whole games give reason for caution. Against seven opponents regenerated per version with field seed 700, the average finishing position was 3.5 for pairs-first and 4.4 for board-first. Board-first had averaged 3.25 with fixed rewards. The new **Full game** uses a separate field, seed 900. Two buyers there actually cast the spell. Keep that field separate from these comparisons.

**Leave out both guaranteed offers.** In 15 eligible runs across the three main policies, the first fresh shop opening at tier 6 showed a tier 6 unit only three times. We tried filling one fresh slot at the new tier if the shop missed, first for tiers 5 and 6, then only for tier 6. Both versions pushed hoarding to six wins in eight starts against ordinary pairs. That meets our rejection threshold. Try giving the player a reason to change an existing board at high tiers before increasing access again.

## What happened on 12 December

[Play on Windows](../../tools/shop_trial/Play.cmd) and choose **Earlier shops → Fixed rewards → Turn 4**. You can level and buy the cheaper third copy. The other costs one more gold than you have left. Would you sell the spare, take both before levelling, or freeze? Use Esc to try again. [Reproduction steps](../../tools/shop_trial/README.md) cover the game and the screen below.

**Take fixed rewards into a human playtest.** In the turn-two position, holding a formed triple through a level now gives a tier-two reward. Freezing and combining after the level still gives tier three. Against the three opponents, freezing left 40, 37 and 34 health after the next two fights. Buying and casting immediately left 40 against all three. The frozen line built the stronger board against immediate casting in each comparison. How much health would you trade for that?

Hoarding pairs is still a risk. It beat buying thirds as they appeared on five of eight starts with fixed rewards, one short of the rejection line. All eight starts included a deferral. Three hoarders had already taken lethal damage by turn eleven against the levelling opponent. Keep the result provisional.

**Set the visitors aside.** In the turn 5–9 window board-first took an above-tier visitor in all eight starts, but only on turn five. By turn eight even that player had reached tier five every time. The late board score against levels-first fell from 65.5% to 54.5%, with gains on only two starts. Pairs-first improved from 65.2% to 71.3%. Casting immediately also favoured the visitor version for pairs-first. The offers helped a player waiting for copies and did little to give a developing board a second wind.

Those are board scores over eight shop seeds, with repeated fights per board. The buyers judge printed stats and miss synergies. The separate complete games used seven fresh opponents per variant. Each field had three distinct leading tribes on turn eight and no card on more than three boards. Automated games establish playability. Whether a decision feels worth another run is still open.

## Change one thing

**A · Control.** Keep `efdc799c` playable. The [reward](../../src/core/mechanics/effects/triple_reward.gd) looks at your tier when **cast**. Buying a level leaves the shop intact. Gold carries and waiting makes the next level cheaper. Keep spell slots, prices, card text and combat identical across tests. Skip ordinary placeholder spells in the scripted lines in every version.

**B · Two visitors.** The woodland moves on even when you stay put. At turn start, the first two empty unit slots from the left each have a minimum tier. On turns 1–2 the minimum is tier 1, 3–4 tier 2, 5–6 tier 3, 7–8 tier 4, 9–10 tier 5, then tier 6. Draw between this minimum and the higher of the minimum and your shop tier, inclusive. At shop six on turn nine the visitors can be fives or sixes. Upgrading never reduces their floor. Keep the usual eligibility checks and weights per card. Mark the offers and show their usual prices. Retained cards stay put. With one hole you get one visitor, with none you get none. No credit carries forward. Refreshing replaces them with ordinary offers, even on a free refresh. Buying a level changes future rolls and Discover as usual.

A tier-three player on turn nine could spend six gold on a tier-five card. Levelling buys repeated access to a wider pool. Rolling costs the two opportunities on display. Freezing a full shop costs tomorrow's visitors. This is deliberately generous enough to tell whether a player who fights for the board can still change direction. Watch for the reverse failure, where nobody wants to level.

**C · Separate timing test against A.** No visitors. Stamp the reward one tier above your shop at the instant three copies combine, capped at six. Display it then. Holding the golden unit, waiting for hand space or casting later cannot increase it. Keep the timing of delivery and casting. Test a level before and after formation. Check whether the best move simply shifts to hoarding pairs or freezing the third copy. Try B plus C only if each has earned a reason to exist.

## How to reject a bad version quickly

Use a small Godot test with legal recruit commands and real combat. Write only the missing scenario driver if necessary. No league project. Before comparing builds, save the scripts, seeds 101–108 and tie breaks. For each seed play three lines under each version's own rules.

- **Board first** buys and plays the best immediate improvement before levelling, then levels if affordable.
- **Pairs first** stays on one through turn four, takes triples before pairs, spends up to three rolls per turn hunting copies, then levels as fast as possible. Cast banked rewards on reaching tier five or turn eight, whichever comes first. Also check turns 8 and 11 with immediate casting.
- **Levels first** upgrades whenever affordable before buying, then plays the best remaining improvement.

For the simple buyer, use printed Attack plus Health, replace the weakest only for a gain, break ties left to right. Fill empty slots front then back. Sell displaced units before the next buy. If the hand would overflow, sell the weakest spare first. Spend remaining gold on further improvements. Pick the strongest Discover the same way. Cast other lines' rewards immediately. No other rolls, sales or freezes in this screen. This crude buyer misses synergy. Manually replay any apparent dead end with a sensible build before blaming the shop.

Fight each pair of lines on turns 4, 8 and 11 in both seat orders, using fresh same-version boards and 20 matched fight seeds (201-220) per board pair. Score a draw as half. Keep these as independent board comparisons, separate from full-game survival. Record gold spent on levelling and rolls, reward tiers, purchases that made the board and the last shop passed. Identical seeds do not guarantee identical offers. Never bypass [record compatibility](../../src/core/records/record_build.gd). Generate fresh ghosts per build for complete games. Include at least two traces of each of the three main lines, with at least three different dominant tribes across the seven turn-eight boards and no single unit on more than four boards. If the field fails that check, label the run a stress test. Keep the old hard field for its matching build only.

- **B earns a full playtest** if board-first buys and fields a visitor above its shop tier on turns 5–9 in at least four seeds and improves against levels-first on turns 8 and 11 combined, with gains in at least three seeds. If fewer than four seeds even offer that opportunity, the test is inconclusive. Reject if pairs-first gains as much as board-first or more against levels-first over A, if levels-first scores 25% or less against either rival, or if any line scores at least 75% against each rival across the two late checkpoints. Check the conclusion against the immediate-cast rerun.
- **C earns a full playtest** if it closes the delayed-cast gain and leaves multiple sensible ways to handle a third copy. Test buying and casting, holding the spell, levelling and freezing, and walking away against weak, close and punishing opponents for the next two fights. Compare remaining health and fight the resulting boards head to head with swapped seats. Reject if delaying formation wins on both measures in two of three situations.
- **Try to break C over a whole run.** On the same eight seeds add a fourth line to A and C. Follow pairs-first, but until tier five or turn eight, pass third copies and freeze a visible third at turn end instead of rolling it away. Keep levelling from turn five. Buy held thirds and cast as soon as the target is reached. Count actual deferrals, missed rewards and board strength. For health, replay the same-version boards against the levels-first line each turn using ordinary damage, tracking lethal separately. Compare against ordinary pairs-first at the same checkpoints. Count only seeds where the hoarder actually deferred a third copy. Reject C if the hoarder beats ordinary pairs-first in at least 75% of those seeds. Use the combined turn 8 and 11 result per seed, with ties counting for neither. Require at least four informative seeds. With fewer, report an inconclusive result and repeat all eight with a fixed two-pair opening and a visible third. Score that set separately.
- **Stop** if neither helps. Inspect missed buys before trying a broader change. Automatic shop levelling would change the owner's investment decision and needs a fresh conversation.

These cutoffs screen for obvious failures. They cannot measure fun. For a survivor, play a whole game with varied opponents, then look at the final boards. Which buy did you regret? What did you nearly pull off? If the answer is “I should have rolled better”, find the last turn with a real alternative. Bring that turn to the owner.
