# Resume Bramble

Read [the live checkpoint](../STATUS.md) and [the intent behind it](../design/judgment.md). Check the latest owner message first. The owner started the formation trial on 13 December. Nothing here schedules a run.

## On entry or after compaction

Run `python scripts/resume.py` from the repository root. It reports the branch, last playable ancestor, cached remote coverage, uncommitted changes, interrupted Git operations and local run reservation. Check the current thread, other active Bramble sessions and any recorded jobs separately. A reservation coordinates cooperating worktrees in one clone. It cannot see independent clones, enforce a deadline on a running process or determine user consent.

The Windows project checkout owns edits. The Optiplex can test an exact snapshot. Agree on resources before heavy work. Never have a second session independently resume from its old main. Use `git worktree list` to find the matching checkout. If the plan and Git disagree, reconcile from the latest instruction, commits, diffs and logs. Preserve unfinished work. Never reset the checkout to satisfy the checker.

## For an explicitly authorised unattended stretch

1. Confirm a unique run ID, the owning session, and the cutoff with its UTC offset. Use `python scripts/resume.py --begin RUN_ID --until ISO_TIMESTAMP` on the designated desktop. A fresh start requires a clean checkout. Record the owner instruction, ID, cutoff, current aim and active jobs in the checkpoint. A routine interactive turn needs no unattended reservation.
2. If requested, arrange a few one-off wakeups in the same session before the cutoff. Give each the same ID and a short delivery window. Never start a second coordinator. Before continuing, check for a later stop, conflicting owner, active work, changed brief or expired deadline. Run `python scripts/resume.py --check RUN_ID`. A failed check calls for inspection. Reconcile a known interrupted edit with its owner before proceeding. Never create a new reservation from a wakeup.
3. Replace the checkpoint at a playable boundary, before expensive jobs or at handoff. Commit small coherent changes locally. Keep the last working build. Record what failed and why, the exact next move and the evidence that would change your mind. Keep an example reproducible with the rules, field, seed and moves. Closing the trial discards its history.
4. Reserve time to test, restore a playable fallback if necessary and clean up your own processes. A stop from the owner takes precedence immediately. Cancel remaining wakeups, close the matching reservation with `python scripts/resume.py --close RUN_ID` and leave the handoff current. An expired reservation stays blocked until explicitly closed. A closed ID cannot restart.

For a fresh session, ask it to explain the next player decision, what would disprove the current idea, what it can change and whether it has authority to start. If it can't answer from these files, fix the handoff.

## Recovery copy

**Eight Attack and Two Guards.** On Windows open `.copies/grove-eight/Eight Attack.cmd` for turn 7, seed 103 on 1824, or `.copies/grove-two-guards/Two Guards.cmd` for turn 13, seed 230 on 2840. Both are full Forage games on `.copies/grove-64dcce3c/` with ordinary autoplay through the preceding shops. Hover the portrait marked by crossed swords. Use **Show hint** if you get stuck. **Esc** can reopen a turn until you act in the next shop. Both launchers accept `--check`. The [evidence](../design/shop-experiment.md) and 37-second film `.copies/grove-reel/Eight Attack.mp4` give away the moves.

The film uses actual turn 7 input and combat on `1c6084e4`, before the replay toolbar changed. Slow motion and close-ups show the hit and the return. The edit places game sounds from the cue log. No speaker check. Find the final 1280×720 captures under `.copies/grove-private-view/runs/` in `finalEight`, `finalGuards` and `finalLoss`. The previous table survives at `b4dd3b22`. To try that version without changing launchers, set `BRAMBLE_EIGHT_GAME` or `BRAMBLE_GUARDS_GAME` to the absolute path of that snapshot for the test process.

Storage on 13 December. Only retired private test copies listed in `.copies/grove-hall/cached-textures.txt` had their duplicate imported textures removed after hash comparison. Before rerunning one of those scratch projects, copy the matching `*.ctex` files from `.copies/grove-09fb93de/.godot/imported/` into its `.godot/imported/`. No playable snapshot or capture depends on those copies.

**Gate Warden.** Open `.copies/grove-read-rival/Gate Warden.cmd` on this Windows checkout. Its matching game is `.copies/grove-09fb93de/`. The launcher rebuilds ten shops on 104, field 1832, with Graft and normal autoplay. Review the previous meeting, try the turn yourself or choose **Show hint**. After combat the guide names the victim. **Esc → Replay turn 11** works through the untouched next shop. Use `--check` for the full input path. The [evidence](../design/shop-experiment.md) and local film `.copies/grove-reel/Gate Warden.mp4` give away the solution.

Watch `.copies/grove-reel/Which 12-24.mp4` or open `.copies/grove-twin-turn/Which 12-24.cmd` on Windows for turn 9 at `e059ab8a`. This uses seed 154 and its usual field 2232. The launcher plays eight shops with SimpleBot declining Graft, then gives you control. The guide folds away when comparing the choices. Use **Esc** during the turn, fight or untouched next shop to replay. The launcher’s `--check` tests both choices, Second Shift, free play, a finish and a retry. The matching full game is `.copies/grove-e059ab8a/Play Graft.cmd`. Keep that folder with the sibling Godot runtime. See [what changed](../design/shop-experiment.md).

On Windows each Grove checkpoint lives at `.copies/grove-<playable commit>/Play Bramble.cmd`. The build in [STATUS](../STATUS.md) includes the most recent verified changes. Open `.copies/grove-standard-turn/Play the film turn.cmd` for [Last Standard](../../tools/shop_trial/README.md) at `3508acbb`, seed 116 on field 1928. Press **Esc → Replay turn 5** to try the other Keepsake or **Try two Hoppers** for a different formation. Both have guides. The earlier Swarm Horn film is at `.copies/grove-horn-turn/Play the film turn.cmd` with `a58a2af1`, seed 100 on field 1800. Both replay four real shops before handing over the fifth. Keep their matching snapshots and the sibling Godot runtime intact. The clips and capture recipes are in `.copies/grove-reel/`. The last build before Keepsakes is `332b7132`. See [Living Grove](grove.md) for the run window and original assessment.

The private opponent test in `.copies/grove-gardener/` found a recording limit. [GhostRunWriter](../../src/ghosts/ghost_run_writer.gd) fingerprints the files on disk. A recorded opponent holding an uncast Graft or Second Shift at the end of a turn fails with “missing card data”. The current opponents cast Second Shift immediately and ignore Graft. A human can hold both and retry normally. See `.copies/grove-carry/RESULTS.md` for a tested private patch if a future buyer holds either spell. Keep incompatible fields separate.

The separate Windows sketch `.copies/grove-orchard/Feed the Hopper.cmd` pairs two opponents with opposite weaknesses. Its README includes the moves, the private code changes on `3508acbb` and their limits. Use **R** to retry and **V** to change rivals. The regular launcher has no meal rule.

Prefer the [Windows viewport procedure](#window-checks) while the Optiplex is timing other projects. The local scripts `.copies/grove-hall/package.ps1` and `backup.ps1` capture the current Git commit. Check the archive covers any new dependencies first. The launcher check covers the guided Sentry shop. Run `python .copies/grove-hall/verify.py <playable commit>` on the eight-digit snapshot. This includes a fresh full game and retries. Add any new focused checks and look for their completion markers. Keep the launch excerpt, proof and cutoff current after compaction.

### Window checks

Use the local `.copies/grove-private-view/README.md` and `private.py` with trusted, isolated copies. This records the game viewport on a separate Windows desktop. The GPU and clipboard are still shared. Require the scene's own success line, the expected frames and zero active processes on exit. On the Optiplex agree on a window before parallel work. Even the headless gate can interfere with timing tests.

### Earlier builds

On Windows, `.copies/second-shift/Play Bramble.cmd` opens Second Shift at `87c84ded`. For the previous guided build use `.copies/guided-practice/Play Bramble.cmd` at `73efc8a5`. The original at `bd758cd7` remains in `.copies/hand-me-down/` and the 12 December trial at `4e89bfa5` remains in `.copies/third-copy/`. All use the sibling Godot runtime. Keep these fallbacks intact. Use the [tracked launcher](../../tools/shop_trial/README.md) for the evolving trial.

Git bundles of unpublished work are held separately from the checkout on the Optiplex in dated directories under `~/backups/bramble/`. They require the December dev and main commits in [the transition notes](restart.md). Verify the chosen bundle with `git bundle verify` and inspect its heads before restoring onto a separate branch. A bundle is a snapshot. Check for newer work.
