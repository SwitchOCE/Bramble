# Working on Bramble

Bramble is a woodland auto-battler in pre-production. Read [STATUS](docs/STATUS.md) for the current question and the order of work. Use [design judgment](docs/design/judgment.md) to recover the reasons behind it. The owner suspended the old roadmap on 12 December 2026. Old queues, plans, dashboards, automation instructions and handovers are historical. Never restart a job or take a decision from one.

The [project index](.claude/skills/README.md) separates specialist procedures from optional creative references. Let the current player problem guide the work. Earlier examples can be challenged or skipped.

## How we work

- On 12 December the owner said “I think you should have all those authorities” and “I'm happy with you being the primary creative and technical lead.” On 13 December the owner clarified “I want you to orchestrate.” The lead owns the player experience, priorities, technical direction, review and integration. Give focused Astra agents implementation, art or verification ownership with clear interfaces. Review playable milestones, limit reporting and keep the lead out of day-to-day implementation. Neon may assist with performance. Other models advise only at the owner's request. No standing council or reporting rounds.
- Make ambitious, reversible changes. Compare one change at a time, then keep going. A promising experiment can become a **provisional assumption** for several iterations. Change your mind when evidence warrants it. Preserve a way back and explain what would change the decision. The owner's enthusiasm for a build doesn't settle each rule in it.
- The owner retains fundamental changes of direction, permanent rule adoption, public release, spending, personal data and irreversible commitments. When one needs a decision, park it and continue independent work. Bring one playable build, one turn worth trying, and at most one material question.
- Start with [the checkpoint](docs/STATUS.md) and `python scripts/resume.py`. An unattended run needs a current go-ahead and a cutoff. Follow [recovery](docs/orchestration/resume.md). A checkpoint, schedule or stale conversation cannot grant permission to start.
- Keep **lead and stained glass** across cards and UI. Preserve the staggered 4–3 board unless the owner reconsiders it. In combat, only attacks move a card towards another card. A new drawn effect needs a design pass and owner approval of the picture before implementation ([owner decisions V1 and V7 recorded in the pilot draft](docs/workstreams/fight-animation-24-nov/practice/GUIDELINES.md)). Read [art direction](docs/design/art-direction/README.md) and the [owner's instruction](docs/design/owner-notes/2026-11-15b-stained-glass-direction.md). Follow [ux-copy](.claude/skills/ux-copy/SKILL.md) for in-game wording even if it is missing from the skill list. Use [owner notes](docs/design/owner-notes/) relevant to the task. The [ideas log](docs/design/owner-ideas-log.md) is for inspiration.
- Look up what ships in `src/core/`, `src/content/`, `src/game/` and [the playable table](src/table/). The [rulebook](docs/design/rulebook.md) includes proposals. Keep examples and archived work labelled. A prototype can stay local until we know why to keep it.
- Use one playable trunk, `main`, with short branches and pull requests. Use a PR unless the owner explicitly requests a direct push. See the [December transition](docs/orchestration/restart.md). Keep the old baseline available. A merge does not approve game design, publish a build or authorize a release.
- Run focused checks for a sketch. Before integrating gameplay, run `scripts/check.sh` and a complete game. For rules changes check [engine parity](tools/league/PORTING.md), the intentional rules hash update and regenerated compatible ghost fields. Keep recorded decisions reproducible. Report separately what passed, what was skipped, what was played and what remains uncertain. Check the summary even on exit 0.

## Machines and data

- On the main PC use up to half the cores and half the free memory for heavy work without asking. Use what the job needs on the Optiplex. Time-limit Godot, Wine and virtual displays. Comparison copies go under the worktree's ignored `.copies/`.
- Use [R2](tools/assets/README.md) for large files. Small finished assets read by a tool or the game can stay in Git. Verify backups before removing originals. Keep private notes, local feedback, distribution details and credentials out of Git.
- Share a build only on request. Build macOS only on the owner's explicit request. See [setup](docs/CLOUD_SETUP.md).

## Owner notes

Owner notes in `docs/design/owner-notes/` hold the owner's instructions: rules and "do this" statements to agents. They are not for the owner thinking out loud or talking a design through. That stays in chat, or in the doc it shapes. A design decision goes in the doc it changes, quoting the owner's words.

**When to write one:**
- The owner gives a rule, or a big "do this" that agents outside this conversation must follow. A small ask inside a task goes in that task's brief, quoted.
- The owner asks for something to be recorded as a note.
- **Propose one:** the agent talking to the owner proposes a note when the owner says something important that will pass through workers or a long session, where it could get diluted or lost after compaction. Write it only on the owner's yes.

Commit a new note on the working branch and give workers its path. A rule whose wording the owner approved in `CLAUDE.md` needs no separate note.

**When to remove one:** when the work a note was written for is done, or the owner says the session is over, the agent lists the notes written for it, one line each, and asks the owner which still hold. Delete the ones that don't. An agent that later finds a note that is finished or contradicted tells the owner and asks. Before deleting a note, fix the docs that link to it: quote the owner's words there, or drop the link. Git history keeps deleted notes.

**While a note exists,** it's the owner's words. Never reword, summarize over or "improve" it. If the owner says a note misheard them, fix it. A changed instruction gets a new note that says what it replaces. The old note is removed if none of it holds.

**Transcribing:** remove filler words, repeats and clear dictation errors, and add punctuation. Reordering into sections is allowed. Keep a word you aren't sure of as heard and add your guess as *[probably "…"]*. Before committing, show the owner any guess that would change what agents do. Mark any other interpretation of yours as *[italic bracketed editor notes]*.
