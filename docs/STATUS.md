# Bramble · 15 December 2026

**Make an ordinary turn a pleasure to play.** Picking up a fighter, finding its place and feeling the first hit should belong to the same world. The current priority is presentation and game feel. Keep the rules, economy and opponents fixed so we can judge what the presentation changes. This page sets priorities. The v0.11 roadmap remains suspended.

## Resume · 15 December

- Owner: The lead coordinates the work. The owner chooses the creative direction and judges the playable result.
- Branch: `main`
- Playable: `a4cea49e`
- Handoff: [Visual direction brief](#1-choose-the-look-of-the-table) · [Play](../README.md) · [Recovery](orchestration/resume.md). Planning agreed. No direction selected or implementation started.
- Next: When asked to start, capture the current table and compare three high-fidelity designs for the same crowded shop, inspection and drag. Carry the comparison through to combat. Bring one recommendation and pause for owner feedback.
- Proof: [One Bad Apple](design/shop-experiment.md#13-december--one-bad-apple), turn 7. Buy Crab-apple for the front right and The Eighth Plague for the back centre, then follow the Pip's death and the resulting hit. Compare the same actions at the same display size.
- Pending: Owner review of the visual comparisons, then a refined favourite. A playable turn with sound and music is the next milestone. No unattended run is scheduled here.

## 1. Choose the look of the table

Use *The Bazaar* as a reference for [how the scene frames play](design/sources/2026-11-11b-art-meets-in-the-middle-and-framing.md) and [how players inspect cards](design/reference-clips/README.md). Take the sense of light, depth and ethereal beauty in *Ori and the Blind Forest* as inspiration for the room and music. Give Bramble its own materials, art and score. Keep [lead and stained glass](design/art-direction/README.md) and the staggered four-over-three board.

Explore three ways to make the table beautiful and easy to read.

- **Refine the present layout.** Rework the surfaces, light, slot edges and spacing. Keep familiar controls and find a better position for the tooltip.
- **Make the table tangible.** Try recessed settings for glass pieces, controls built into the table and a dedicated place to inspect a card. Start here as the lead's recommendation.
- **Recompose the room.** Change where information and actions live. Use the architecture and light to frame the formation. Give this option room to surprise.

Start with the hardest view. Can a player read the whole tooltip, compare the price with their gold and still see the fighter they might replace? While dragging, can they distinguish empty, occupied and legal positions and see who benefits? Revise any design that needs smaller text, missing controls or a conveniently empty board to work.

Show each option alongside the current game at play size. Use the same cards, numbers and text for each comparison. Show the opening shop, full shop, inspection, drag and populated fight. Use finished materials and lighting. Point out what becomes easier to see and what each choice costs. Ask which elements to keep, refine the favourite and return for approval before implementation. A still can settle composition. Weight, timing and sound need play.

## What follows the visual decision

2. **One exceptional turn.** Try a complete purchase, placement, fight and return at normal speed against the original. Compare original music sketches over the same actions at matched loudness. Try an upbeat but uncluttered pulse with space for glass, wood, hits and silence. Check speakers and repeated listening. Let the owner choose by ear and judge the whole turn before expanding it.
3. **Recruitment.** Carry the chosen feel through buying, moving, selling, refreshing, freezing, levelling, combining cards and choosing rewards. Try a busy shop without guidance.
4. **Combat.** Follow anticipation, contact, abilities, deaths and the result in a crowded fight. Keep the [motion decisions](../CLAUDE.md), including picture approval for new drawn effects. Check readability at game speed and with reduced motion.
5. **A complete game.** Connect menus, transitions, music, results, review and retry. Check first impressions, fatigue and touch interaction across a full match.

These are future outcomes. Plan each after reviewing the previous one. At each handoff update Resume with the latest evidence, the decision made, what remains open and where to stop next. Keep personal feedback and unpublished review materials private. A merge alone does not settle a creative choice.

## Gameplay on hold

After the presentation review, revisit whether players still want to spend on a full board and how often unexpected mixed builds emerge. Watch for a Mouse moved before casting, a returning ally on a Nurse Log or a marked offer given up to Hedge Toll. Keep the [counterexamples on 12127 and 12136](design/shop-experiment.md#14-december--second-chance) and [design judgment](design/judgment.md). Preserve improvement every turn and depth in the shop.

The [Squire search](design/shop-experiment.md#14-december--can-i-beat-the-same-guard-twice) placed in the top three across six starts without buying after turn seven. If that still matters when balance work resumes, compare rewards for new recruits, reject a routine swap and check rival openings across independent shops. Game 72 preserves the returning Guard comparison. Keep the earlier launch at `26224878` for recorded opponents. Match history lasts until exit and older records still need their earlier rules.

## Parked

New tribes, hero powers, comprehensive balance runs, the four Badger and Overrun decisions, Reserve tuning, a full keyword rewrite, glass layouts outside the selected scenes, mobile redesign and rulebook completion can wait. Reopen a specific item if it blocks the current playtest. Keep the [owner's ideas](design/owner-ideas-log.md), [taste examples](design/owner-taste.md) and [rules questions](design/review-queue.md) as references. Old workstreams, assurance boards and council proposals assign no work.

## What runs today

Press **F5** in Godot and choose **Play**. The [play guide](../tools/shop_trial/README.md) covers Trade Routes, Keepsakes and practice positions. The shop and fight share the same table. Try **See boards** at the end to change one decision. These rules are provisional. The older comparison build is `efdc799c` from 10 December.

[Rulebook v0.11](design/rulebook.md) records decisions and proposals. [Rules code](../src/core/README.md) and [card data](../src/content/) show what ships. The [November build notes](ideation-track-2/README.md) are historical. [Repository handover](orchestration/restart.md) covers branches and recovery.
