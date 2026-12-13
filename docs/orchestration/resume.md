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

For the first Keepsakes build, run `.copies/grove-a58a2af1/Play Bramble.cmd` on Windows. To play without Keepsakes, use `.copies/grove-332b7132/Play Bramble.cmd`. The two local films are in `.copies/grove-reel/`. The first tests a turn 7 decision in Second Shift. The other follows Swarm Horn in a normal game. See [Living Grove](grove.md) for the time window and original assessment.

On Windows, `.copies/second-shift/Play Bramble.cmd` opens Second Shift at `87c84ded`. For the previous guided build use `.copies/guided-practice/Play Bramble.cmd` at `73efc8a5`. The original at `bd758cd7` remains in `.copies/hand-me-down/` and the 12 December trial at `4e89bfa5` remains in `.copies/third-copy/`. All use the sibling Godot runtime. Keep these fallbacks intact. Use the [tracked launcher](../../tools/shop_trial/README.md) for the evolving trial.

Git bundles of unpublished work are held separately from the checkout on the Optiplex in dated directories under `~/backups/bramble/`. They require the December dev and main commits in [the transition notes](restart.md). Verify the chosen bundle with `git bundle verify` and inspect its heads before restoring onto a separate branch. A bundle is a snapshot. Check for newer work.
