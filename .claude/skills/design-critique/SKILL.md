---
name: design-critique
description: "Review Bramble screens, game UI patterns and mock-ups, check layout and accessibility, or hand off a design."
---

# Read the table as a player

Start with the player's next decision and the [art direction](../../../docs/design/art-direction/README.md). Keep lead and stained glass. Use `game-ui-design` for broader methods if available. The checks below stand alone.

- The board is 4 front and 3 behind, the back row offset half a slot. "I want the board to be 4 and 3 if I possibly can get it. If we really can't do it, okay, I'll reevaluate." Treat a breach as a top finding for the owner.

## Direction open to revision

Check [the owner's distinction](../../../docs/design/sources/2026-11-14-layout-rules-were-suggestions.md), [L1 decisions](../../../docs/design/look-l1/decisions-l1.md) and [buy screen spec](../../../docs/design/look-l1/buy-screen-l1.md) against current instructions and the actual screen. Explain departures with evidence.

- Tall hexes have regular point angles and a 0.56 width-to-height ratio (140 × 250 at 1920 × 1080, L8 and L24). Keep unit size consistent across shop, hand and boards. Keep the board centred horizontally and stable in size across phases. It can move vertically. Give the boards the space.
- Group tier, refresh and freeze with the shop. Check a full seven-card hand. L1 shows full-size cards half below the edge, the scoreboard left with your hero at its foot and End turn bottom right (L10, L31, L33). That spec covers buying. Check fight layout separately.

## Review and handoff

1. At play size, follow the eye from offers to gold to board, or from attacker to target. Check grouping, aligned edges, stable counters and one action accent distinct from tier, tribe and buff colours. Check portraits, stats and badges at unit size, in greyscale and over busy art. Give colour cues a second signal.
2. Inspect unaffordable, full, held, valid and invalid drop states as relevant. Can you see the changed numbers during drag? Check keyboard, pointer and touch targets where supported. Follow a chained trigger and consider reduced motion. Mark motion and fight feel unjudged from stills. For a requested deeper audit see [accessibility](../../../docs/archive/project-skills/accessibility-review/GUIDE.md).
3. Trace sizes and tokens through [the L1 reader](../../../src/glass/l1_layout.gd) to [layout data](../../../assets/glass/l1/layout.json). Check actual consumers before reusing [older values](../../../assets/glass/layout.json). Compare existing components and states before adding a new pattern. [Design lab](../../../docs/archive/design-lab/) screenshots are under `archive/design-lab-2026-11-12`.
4. Lead with the most consequential player problem, an observed example and the smallest fix worth testing. In any handoff label **each number and rule** in every table as owner decision, mock-up choice or proposal. Cite the source. Record measured implementation separately. Lab dimensions and HTML are references. Include state changes, input, screen sizes, timing, sound and reduced motion where relevant. Use `ux-copy` for wording and `bramble-motion` for beats.
