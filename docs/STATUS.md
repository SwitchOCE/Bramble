# Bramble · 16 December 2026

**Next · Rose Window review.** Play the latest tested build from the unlisted bookmark. Anyone with the link can play. There is no sign-in. Keep the address out of Git. [Web playtesting results](orchestration/web-playtesting.md) and [operation and rollback](orchestration/web-operations.md) cover the engineering milestone. The v0.11 roadmap remains suspended.

## Resume · 16 December

- Owner: The lead coordinates the work. The owner chooses the creative direction and judges the playable result.
- Branch: `main`
- Playable before the fight audio pass: `bd122cc4`
- Handoff: [Web playtesting results](orchestration/web-playtesting.md) · [Play](../README.md) · [Recovery](orchestration/resume.md). CI cleanup landed in [#290](https://github.com/SwitchOCE/Bramble/pull/290), web play in [#291](https://github.com/SwitchOCE/Bramble/pull/291). Refresh for the latest successful release.
- Next: Try Practice → One Bad Apple on turn 7 at normal speed. Judge the paintings, swap, upgrade control and music. Keep gameplay, opponents and economy fixed.
- Proof: Hosted Chromium finished game 498344, opened See boards, retried turn 5, finished again and started game 391481. Practice reached turn 7. The cold transfer fell from 147.2 to 53.4 MB. The presentation gate fell from 359 to 239 seconds and now runs the rendered checks.
- Pending: The owner's Rose Window review and a listening comparison on speakers. The Web Audio signal, loop, mute and volume were checked in Chromium. No public launch or mobile tuning.

### Fight audio · 16 December

Riffle, Palm and Flick share a pool across hit weights. The body sounds at contact, two frames before the number. Hedge Run and Bracken March alternate, starting on a phase chosen for the first exchange. Orchard Light keeps its place underneath. The [method and listening checks](design/fight-audio.md) link to the renderers and sources.

On a build containing this change, follow two consecutive fights through the first collision, faster exchanges and return to the shop. Try Skip and Watch again. Check whether heavy hits read on speakers without obscuring the music. The Web pack preserves the five PCM clips and both loop points. A browser listening pass is still open.

## Rose Window review to resume

**Make an ordinary turn a pleasure to play.** Keep the rules, economy and opponents fixed so we can judge what the presentation changes. The playable turn runs in Godot. See [illustration history and staging](design/art-direction/rose-window/README.md). The earlier study on the Optiplex is at `.copies/table-look-dec/turn/index.html`.

Play through a busy shop without guidance. Check whether the upgrade destination, price and current tier are distinct, whether a swap is easy to follow, and whether the music stays in the background across several turns.

Try [One Bad Apple](design/shop-experiment.md#13-december--one-bad-apple), turn 7. Buy into hand twice from the fourth offer. Place Crab-apple front right and The Eighth Plague back centre. Gold went from 19 to 15 to 9. The friendly Pip fell fifth and Plague hit Grenadier Guard for 5, leaving it on 6 Health. Separately, preview moving Wheat Raider to the second front slot and look for the ally gaining Overrun.

## 1. Choose the look of the table

The owner on 15 December said “Feel free to redesign the cards in any way you see fit” and “I do like a symmetrical kind of feel in terms of left-right balance.” Explore smaller hexagons, new paintings, stat shapes, reminders, icons and spacing together. Keep the shop centred above the formation in this pass. The [November build instructions](design/look-l1/buy-screen-l1.md#1-ground-rules) describe that build. The requirement there to keep placeholder states and seek approval for face changes does not restrict these studies. The [original discussion of keyword placement](design/sources/2026-11-17a-backlog-scope-shop-tooltips-data.md) leaves room to change where the icons go. Keep the fighter visible.

Rose Window combines Oak's recessed table with a central shop and two matching inspection windows. At 1920 × 1080 the board uses 130 × 220 faces on 184 px centres. The hand uses 162 px tall cards so the whole piece fits. Attack and Health have separate panes. The shield on a Guard post and Renown belong to the slot. Standings flank the turn above the shop. The current tier faces the gold and income display. The arrow shows where the upgrade goes. The refresh count shows how many remain at the displayed price.

After playing the study the owner preferred to “stick with the existing art style stuff for now”. The prototype's lantern-lit Relic Seeker worked particularly well. Other repaints were noisy. Fit the original paintings first. The [illustrated history](design/art-direction/rose-window/README.md) preserves the separate layers, vector backgrounds, pose-specific paintings and the original prompts.

The browser study offered Orchard Walk in 6/8 with two dotted-quarter beats at 95 BPM and Evening Air in 3/4 at 78 BPM. Cross-accents in the faster track drew attention away from play. [Orchard Light](../tools/sound/orchard.py) uses one 80 BPM pulse in 4/4. The 32 bars last 96 seconds. Regenerate the loop with `python3 tools/sound/orchard.py` using NumPy and FFmpeg with libvorbis. Inspect the loop point and listen alongside a purchase and a fight.

The three references serve different purposes. [*The Artisan of Glimmith*](https://store.steampowered.com/app/4160210/) inspired the stained glass. Look at how its broad areas of colour remain legible in the surrounding scenery.

Use *The Bazaar* as a reference for [how the scene frames play](design/sources/2026-11-11b-art-meets-in-the-middle-and-framing.md) and [how players inspect cards](design/reference-clips/README.md). Take the sense of light, depth and ethereal beauty in *Ori and the Blind Forest* as inspiration for the room and music. Give Bramble its own materials, art and score. Keep [lead and stained glass](design/art-direction/README.md) and the staggered four-over-three board.

The first comparison explored three ways to make the table beautiful and easy to read.

- **Refine the present layout.** Rework the surfaces, light, slot edges and spacing. Keep familiar controls and find a better position for the tooltip.
- **Make the table tangible.** Try recessed settings for glass pieces, controls built into the table and a dedicated place to inspect a card. Start here as the lead's recommendation.
- **Recompose the room.** Change where information and actions live. Use the architecture and light to frame the formation. Give this option room to surprise.

## Current trial and what follows

2. **One exceptional turn.** The owner chose Rose Window after comparing the full turn. Follow a purchase into the hand, replace a fighter, then watch the first attack and the fifth volley. Test the next change in play at normal speed.
3. **Recruitment.** Carry the chosen feel through buying, moving, selling, refreshing, freezing, levelling, combining cards and choosing rewards. Try a busy shop without guidance.
4. **Combat.** Follow anticipation, contact, abilities, deaths and the result in a crowded fight. Keep the [motion decisions](../CLAUDE.md), including picture approval for new drawn effects. Check readability at game speed and with reduced motion.
5. **A complete game.** Connect menus, transitions, music, results, review and retry. Check first impressions, fatigue and touch interaction across a full match.

Review the playable turn before expanding the presentation work. At each handoff update Resume with the latest evidence, the decision made, what remains open and where to stop next. Keep personal feedback and unpublished review materials private. A merge alone does not settle a creative choice.

## Gameplay on hold

After the presentation review, revisit whether players still want to spend on a full board and how often unexpected mixed builds emerge. Watch for a Mouse moved before casting, a returning ally on a Nurse Log or a marked offer given up to Hedge Toll. Keep the [counterexamples on 12127 and 12136](design/shop-experiment.md#14-december--second-chance) and [design judgment](design/judgment.md). Preserve improvement every turn and depth in the shop.

The [Squire search](design/shop-experiment.md#14-december--can-i-beat-the-same-guard-twice) placed in the top three across six starts without buying after turn seven. If that still matters when balance work resumes, compare rewards for new recruits, reject a routine swap and check rival openings across independent shops. Game 72 preserves the returning Guard comparison. Keep the earlier launch at `26224878` for recorded opponents. Match history lasts until exit and older records still need their earlier rules.

## Parked

New tribes, hero powers, comprehensive balance runs, the four Badger and Overrun decisions, Reserve tuning, a full keyword rewrite, glass layouts outside the selected scenes, mobile redesign and rulebook completion can wait. Reopen a specific item if it blocks the current playtest. Keep the [owner's ideas](design/owner-ideas-log.md), [taste examples](design/owner-taste.md) and [rules questions](design/review-queue.md) as references. Old workstreams, assurance boards and council proposals assign no work.

## What runs today

Press **F5** in Godot and choose **Play**. The [play guide](../tools/shop_trial/README.md) covers Trade Routes, Keepsakes and practice positions. The shop and fight share the same table. Try **See boards** at the end to change one decision. These rules are provisional. The older comparison build is `efdc799c` from 10 December.

[Rulebook v0.11](design/rulebook.md) records decisions and proposals. [Rules code](../src/core/README.md) and [card data](../src/content/) show what ships. The [November build notes](ideation-track-2/README.md) are historical. [Repository handover](orchestration/restart.md) covers branches and recovery.
