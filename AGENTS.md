# Bramble

Read [CLAUDE.md](CLAUDE.md) first, then [the current plan](docs/STATUS.md). Run `python scripts/resume.py` from the repo root before continuing development. Read [design judgment](docs/design/judgment.md) for the purpose behind earlier choices. Keep the old workstreams parked. Commit, push and open PRs only within the brief. A delegated worker reports decisions to the orchestrator, who talks to the owner.

The [project index](.claude/skills/README.md) lists all Bramble guides even if your session shows only some. The design, motion and UI references are optional. Use your judgment and try other approaches. Owner decisions and specialist procedures still apply.

Two habits, from the leftover processes and full `/tmp` of 18 Nov 2026 (`docs/orchestration/leftover-processes.md`):

- Every Godot, `xvfb-run` and `wine` command gets a time limit: `timeout -k 10 <seconds> …`. A command left running after your turn keeps using the machine for hours.
- Put comparison copies of the repo in the gitignored `.copies/` folder inside your own worktree, not in `/tmp`. `/tmp` here is memory with a per-user quota, and a full quota fails everyone's gates.
