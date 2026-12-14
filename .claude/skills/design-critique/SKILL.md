---
name: design-critique
description: "Optional reference for Bramble screens, layout, accessibility and UI handoffs."
---

# What can the player see while deciding?

These questions are optional. Follow the problem wherever it leads. [Current direction and owner decisions](../../../CLAUDE.md) take precedence, including [lead and stained glass](../../../docs/design/art-direction/README.md) and four front slots with three offset by half a slot behind them.

- What catches the eye first? Is it competing with the offer, the price or the next attacker?
- Can I see both allies' new numbers while dragging a card over the board? A still after the drop can miss the whole problem.
- How would I discover the second offer or recognise a spent ability without relying on colour alone?
- Would another arrangement make the choice easier with a full hand, a keyboard, touch or reduced motion?

## Where earlier choices came from

The owner [distinguished suggestions from rules](../../../docs/design/sources/2026-11-14-layout-rules-were-suggestions.md). The [L1 decisions](../../../docs/design/look-l1/decisions-l1.md) and [buy screen spec](../../../docs/design/look-l1/buy-screen-l1.md) explain the 0.56 tall hexes, centred board, half-visible hand and control positions. L24 kept the 0.56 ratio because the art was made for it. L10 kept hand cards the same size as board cards so they feel consistent when dragged. When trying another arrangement, what happens to the crop and the drag? The buy screen leaves fight layout open.

The [L1 reader](../../../src/glass/l1_layout.gd) points to [layout data](../../../assets/glass/l1/layout.json). Some [older values](../../../assets/glass/layout.json) remain, so the actual screen is the best guide to which numbers it uses. [Design lab](../../../docs/archive/design-lab/) screenshots live under the tag `archive/design-lab-2026-11-12`. For a requested deeper audit there is an [accessibility reference](../../../docs/archive/project-skills/accessibility-review/GUIDE.md). The shared `game-ui-design` skill is optional.

For a handoff, label each number and rule in every table as an owner decision, mock-up choice or proposal and cite its source. Record measured implementation separately. Stills alone leave motion and fight feel unjudged.
