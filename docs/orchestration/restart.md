# Repository handover · 12 December 2026

This is a recovery index. [STATUS](../STATUS.md) is the plan. With the owner's permission, this plan retires the permanent split between `dev` and `main`. Keep one playable trunk and test uncertain ideas on short branches. Preserve the old game for comparison.

## Transition · 14 December

The owner asked to take the tested Living Grove work straight to `main` and retire the split. The existing merge `b036c6a7` preserves both histories, so main can advance without rewriting either. `07904b5d` is the tested game. Use [the practice launcher](../../tools/shop_trial/README.md) to play it. Keep `dev` as history. The earlier plan for two separate reviews is superseded. The held documentation PR remains separate.

### Earlier plan · 12 December

The original proposal used `restart/playable-main` from `origin/dev` at `efdc799c` for the reset. At inspection `origin/main` was `259d342f`. The histories differ by one main merge and 444 dev commits. A three-way Git merge produced the exact dev tree `7b989a7f`. No main-only file change needs porting. The 810 paths different from main predate this reset.

Local merge `b036c6a7` joined the histories on `restart/playable-main` without changing the reset tree. The [shop trial](../../tools/shop_trial/README.md) lives separately on `experiment/shop-visitors`.

## Reconciliation · 14 December

The Windows checkout now holds the original glass study and all 15 ignored reference images, verified against the manifest before removing the second checkout. The UI, wording, coordination and referee notes live under [previous work](../workstreams/README.md). The two card analysis patches and the gain-disc port had already landed. Keep the later league fixes.

The measurement arms use different rules and reference sets. Their history and [reproduction index](../workstreams/third-run/comparisons.md) retain all three. Keep the tested engine, leave the proposed power check optional and leave the machine-specific referee scripts in their original commit. Of the 22 origin tips inspected, only the deliberately held PR is outside this history. The Optiplex still holds private material. Check live state before touching it.

## Historical inventory · 12 December

- **Baseline** — `main`, `dev` as above.
- **Already in dev by ancestry** — `orch/balance-2`, `sound/files`, `review/fight-animation-clips`, `review/fight-anim-buffs`, `review/fight-anim-length`, `review/fight-anim-pilot`, `review/fight-anim-rotation`. Retire after confirming there are no external consumers.
- **Same patches already in dev** — `t3/card-power-refight-modes` and `t3/ghost-match-card-exclusions` both compare as applied with `git cherry`. Keep for provenance while the old analysis trees are parked.
- **Deliberately held** — [#273](https://github.com/SwitchOCE/Bramble/pull/273) from `weekend/b4-engine-agreement` at `f425dfea` changes two league READMEs. The owner rejected the 6.6 GB reference setup. Leave those instructions out of main. The smaller alternative remains a proposal.
- **Keep as inputs** — `design/glass-mockups` supplies original glass assets. `ideation/ui-ux` holds the L1 studies and later decisions. `wording/mechanics` is an unmerged text study. Consult the originals when needed.
- **Park the league** — `league/third-run` is the unfinished referee run. Preserve `measure/baseline`, `measure/arm-b` and `measure/arm-c` together as historical comparisons.
- **Leave out** — `balance/powercheck-skill` is an unadopted proposal from closed PR #248. `coord/port-gain-discs` is a gain animation trial. `coord/ui-anim-merge` was a UI and animation integration rehearsal. Do not bulk merge these branches.

## Checkouts at the original inspection

**Windows** has this worktree and the glass mockup worktree. Local `main` matches the inspected remote. Keep the mockups and their ignored source images. Removed two merged branches and pruned 18 obsolete remote-tracking refs.

**Optiplex** has 26 worktrees and 27 branches after pruning nine obsolete remote-tracking refs and removing 30 unused branch pointers already contained in dev or main. The two measurement arms now track their own upstreams. Local `main` and `dev` are older snapshots. The other branches without checkouts are the powercheck proposal, UI merge rehearsal and three measurements above. The slim UI stash is also saved as `archive/stash/ideation-declutter-b2-slim-wip`.

### Preserve before any cleanup

- `39772f4b` detached card-power tree has a staged exclusion test plus local red and blue bot edits and configurations. The staged portion overlaps landed work. Keep the rest separate.
- `0fb43a48` detached match tree has a blue candidate and registry and dependency edits. Its companion referee checkout is `league/third-run`. Keep them together.
- `night/21-nov-build` at `c60fb423` holds a local asset manifest change and build outputs. Its two extra commits are merges. Check storage before discarding anything.
- `main` holds local assurance material and art masters. `plan/fix-round-dev-20-nov` holds local media. Keep the detached `3b06309e` scout checkout for reproducible comparisons.
- Local assurance files and the species artwork outside the repo include private feedback. The historical HTML and asset snapshot are incomplete. Preserve the originals locally. Old boards, schedules and transcripts assign no work.

### Weekend findings to revisit

Keep the off-Git B2 findings as a reference. Two cases matter for later playtests.

- **Section 2 · Grudge display.** A plain keeper before a golden one can show Grudge 1 on a Knight that receives Grudge 2. The [aura](../../src/content/badger/mechanics/grudge_keeper.gd) uses the first keeper. The [payout](../../src/content/badger/mechanics/grudge_pay.gd) correctly uses the highest value under rule 11.7.14. Check both orders when working on card previews.
- **Section 3E · War-drummer and Seed.** The drum currently adds a living Seed to Compost without a death. The weekend team withheld a proposed test pending a design decision. [Existing tests](../../tests/content/cross/test_cross_effects.gd) still cover the Crab-apple interaction. Revisit the intended rule before building a strategy around it.

### Remaining linked worktrees

Retain the T3 bindings. Close completed work in its owning environment after checking ignored outputs. Use `git worktree list` to locate any entry by branch or detached commit.

- **Research or open work** — `ideation/ui-ux`, `wording/mechanics`, `weekend/b4-engine-agreement`, and `t3/ghost-match-card-exclusions` as above.
- **Check local evidence first** — `sound/files` and `weekend/b3-gate-speed` have comparison copies. `weekend/b1-android-emulator` has phone captures. Detached `bcec06f8` is a UI rehearsal with a linked build directory.
- **Completed and eligible for retirement** — `balance/marks-26-nov`, `chore/tidy-21-nov`, `docs/league-data-storage`, `ideation/fight-animation`, `orch/balance-2`, detached ghost build `099cf4b3`, `review/dev-21-nov`, `sound/engine`, `t3/check-stale-card-marks`, `weekend/b2-planted-faults` and `weekend/b5-record-at-turn`. The local balance coordinator and its remote point to different commits already in dev.

Before retiring any checkout, inspect its current changes, untracked files, ignored media and references. Keep any unique work and verify large-file backups. A clean tracked diff alone says nothing about local evidence.
