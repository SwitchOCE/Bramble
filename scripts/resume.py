"""Read the live checkout and checkpoint. Only --begin and --close change local run state."""
import argparse
import os
import platform
import re
import sqlite3
import subprocess
import sys
from datetime import UTC, datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def git(*args):
    return subprocess.check_output(["git", "-C", str(ROOT), *args], encoding="utf-8").strip()


def inspect_checkout():
    branch = git("branch", "--show-current")
    head = git("rev-parse", "--short", "HEAD")
    print(f"{platform.node()} | {ROOT} | {branch or 'detached'} @ {head}")
    print("Remote refs containing HEAD (local view):", git("branch", "-r", "--contains", "HEAD") or "none")
    status = (ROOT / "docs/STATUS.md").read_text(encoding="utf-8")
    section = status.partition("\n## Resume")[2].split("\n## ", 1)[0]
    fields = dict(re.findall(r"^- (\w+): (.+)$", section, re.MULTILINE))
    problems = []
    for key in ("Owner", "Branch", "Playable", "Handoff", "Next", "Proof", "Pending"):
        if not fields.get(key, "").strip():
            problems.append(f"Missing {key} in docs/STATUS.md")
        else:
            print(f"{key}: {fields[key]}")
    if branch != fields.get("Branch", "").strip("`") or not branch:
        problems.append("Wrong branch. Locate the checkpoint checkout before editing.")
    base = fields.get("Playable", "").strip("`")
    if not re.fullmatch("[a-f0-9]{7,40}", base) or subprocess.run(
        ["git", "-C", str(ROOT), "merge-base", "--is-ancestor", base, "HEAD"]
    ).returncode:
        problems.append("Playable commit missing or unrelated.")
    for name in ("MERGE_HEAD", "CHERRY_PICK_HEAD", "REVERT_HEAD", "rebase-apply", "rebase-merge",
                 "sequencer", "BISECT_START"):
        if (ROOT / git("rev-parse", "--git-path", name)).exists():
            problems.append(f"Unfinished Git operation: {name}")
    changes = git("status", "--porcelain", "--untracked-files=normal")
    if changes:
        problems.append("Uncommitted work. Inspect ownership and preserve changes.\n" + changes)
    return problems


def run_state(args, problems):
    # Worktrees in this clone share one writer. Retain closed IDs so stale wakeups cannot reopen them.
    path = ROOT / git("rev-parse", "--git-common-dir") / "bramble-runs.sqlite3"
    if not path.exists() and not args.begin:
        print("No local run registered. Reading the plan does not start work.")
        return not (args.check or args.close)
    now = datetime.now(UTC)
    with sqlite3.connect(path) as db:
        if args.begin or args.close:
            db.execute("BEGIN IMMEDIATE")
            db.execute("CREATE TABLE IF NOT EXISTS runs (id TEXT PRIMARY KEY, owner TEXT, end REAL, closed INTEGER)")
        row = db.execute("SELECT id, owner, end FROM runs WHERE closed=0").fetchone()
        if args.close:
            if not row or row[0] != args.close:
                print("No matching open run.")
                return False
            db.execute("UPDATE runs SET closed=1 WHERE id=?", (args.close,))
            print("Closed", args.close, "Cancel any outstanding wakeups and stop owned jobs.")
            return True
        if row:
            name, owner, until = row
            deadline = datetime.fromtimestamp(until, UTC)
            print(f"Run {name} | {owner} | cutoff {deadline.astimezone().isoformat()}")
            if now >= deadline:
                print("Expired. No continuation. Reconcile and close this run before another.")
                return False
            if args.check == name and Path(owner) == ROOT:
                return True
            print("Reserved. Do not start another writer.")
            return False
        if not args.begin:
            print("No active run. A new run requires explicit authorization.")
            return not args.check
        designated = git("config", "--local", "--default", "", "--get", "bramble.runCheckout")
        allowed = Path(designated) == ROOT if designated else os.name == "nt"
        if problems or not allowed:
            print("Cannot start here. Use the designated clean checkout.")
            return False
        until = datetime.fromisoformat(args.until)
        if until.tzinfo is None or until <= now:
            print("Provide a future cutoff with a UTC offset.")
            return False
        if db.execute("SELECT 1 FROM runs WHERE id=?", (args.begin,)).fetchone():
            print("Run ID already used.")
            return False
        db.execute("INSERT INTO runs VALUES (?, ?, ?, 0)", (args.begin, str(ROOT), until.timestamp()))
        print("Reserved", args.begin, "until", until.isoformat())
        return True


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    action = parser.add_mutually_exclusive_group()
    for flag in ("begin", "check", "close"):
        action.add_argument("--" + flag, metavar="RUN_ID")
    parser.add_argument("--until", help="ISO cutoff including UTC offset, required with --begin")
    args = parser.parse_args()
    for name in (args.begin, args.check, args.close):
        if name is not None and not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_.-]*", name):
            parser.error("Use a nonempty run ID with letters, digits, dots, underscores or dashes.")
    if bool(args.begin) != bool(args.until):
        parser.error("Use --begin and --until together.")
    if args.close:
        return int(not run_state(args, []))
    problems = inspect_checkout()
    ok = run_state(args, problems)
    for problem in problems:
        print("CHECK:", problem)
    return int(not ok or bool(problems))


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    try:
        sys.exit(main())
    except (ValueError, OSError, sqlite3.Error, subprocess.CalledProcessError) as error:
        sys.exit(f"Cannot verify checkout or run. Stop and investigate: {error}")
