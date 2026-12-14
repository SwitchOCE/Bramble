# The third bot run: referee and team briefs (draft for the owner)

> Historical as of 12 December 2026. Assignments and deadlines are suspended. See [current work](../../STATUS.md).

**Status: answered by the owner on 21 Nov (section 11); not started.** Written 21 Nov 2026 by the ghost orchestrator from ghost-plan step 5 and decision 6, which the owner approved on 19 Nov. The owner reads it before anything starts: "You prepare it, we revisit for the third run." No session starts and no bot climbs until the owner says go. Everything marked **Proposed** is my choice, not the owner's.

## 1. Why

The owner, 19 Nov: "do a third bot run after we've removed the minion pool, built out the ghost system, etc." The owner, 20 Nov: "We need strong bots for balance." "They have to hill climb and at least reach a local maximum. Even if it's not the actual maximum, we need to at least reach local. And I prefer not to get stuck at a local maximum."

So the run makes the strong bots that balance is measured with (owner note `2026-11-20a`). It plays the game as it will be played: async, against recorded runs, with no shared pool. Its kept bots go to the balance orchestrator. Balance tunes from bots that passed the stopping test (owner: "Only passed bots"), and may change a card the card report marks before that (section 8).

## 2. What carries over from the league, and what changes

The league brief, `docs/workstreams/bot-league/brief.md`, still holds where this page doesn't replace it: the isolation of the clones (section 6), what teams may and may not do, port bugs reported at once, equal caps, hand-ins as tags in the clone, and the checks for cheats and harness bugs (section 8). The owner on the league: no extra cheat checks, and the teams are trusted.

| | League (18–19 Nov) | Third run |
|---|---|---|
| Game | live 8-player lobbies, shared pool | **one bot against 7 recorded runs**, no pool (rulebook 2.1.5) |
| Scored by | fixed matches at deadlines, red against blue | **a climb**: each team's new version against its own current one, paired on the same seeds and the same 7 ghosts (decision 6c) |
| Ends | after 3 matches | when **both bots pass the stopping test** after their restarts, or the owner stops it |
| Teams | red and blue sessions | the **same two sessions carry on** with their notes (decision 6d A) |
| Referee | the league's referee session | the same (decision 6e) |
| Rules | frozen engine `league-engine-v1` | frozen per climb: **no card numbers change while the bots climb** (owner: "Freeze per climb"). The referee can stop a climb for a card the card report marks (section 8) |

## 3. Before it starts (the referee)

1. **The engine tag.** Tag `dev` as `third-run-engine-v1` at the merge of the Rust ports of PRs 232, 241 and 242. It holds the batch-1 cards (PR 222), step E's proof (PR 225), ghost matches for the teams' tools (PR 226), and the waiting pile, board buys, swaps and merge-aura fix from the fix round. Rules hash `fa1d51ecc796…`.
2. **The clones.** Merge `third-run-engine-v1` into `league/red` and `league/blue` in `/home/alex/league/red` and `/home/alex/league/blue`. Each team's tools crate moves from `league::matchrun::run_factories` (live) to `league::ghostmatch::run_factories(&args, new, old, field)`. A team's diff is then checked against `third-run-engine-v1`, not `league-engine-v1`.
3. **The fields.** Two folders of ghost runs, each made with `tools/league/proof/make_field.sh` (1,000 live games of the final league bots, cut and verified):
   - **The climbing field**, which grows. It starts as `/data/third-run/field-fa1d51ec`: 8,000 runs from red-m2 and blue-m2 at rules hash `fa1d51ecc796…`, made 21 Nov. Every kept version's runs are added (decision 6b), and the field keeps the newest **[Proposed: 4,000]** runs per bot version, so old versions age out. **Once kept versions can fill the field, the starting bots' runs are removed** (the owner's yes, 26 Nov). Before each scored match the referee checks that the candidate's average place on the field is worse than about 3.5; if not, the field is too weak and is rebuilt from the newest kept versions.
   - **The reference field** for the stopping test: **[Proposed: a 1,500-game field, about 12,000 runs, cut fresh from the current kept versions at the start of each stopping test (about 45 minutes) and frozen for that test]**, so every neighbour in one test meets the same opponents, and the opponents are as strong as the bots being tested. It must be that big: a stopping-test match needs about 1,510 seed pairs, each pair uses 7 runs, and no run is used twice in a match (section 9).
4. **The teams' practice field.** Each team gets read access to the climbing field only, never the reference field.

## 4. One thread count

The final league bots time their search by CPU, so the same game at a different thread count can play differently (19 of 20 games matched at 1 against 8 threads). Every scored match and stopping test uses **[Proposed: 4 threads on cores 2–5, `--clock-ms 1000`]**. The teams' practice uses cores 0–1, one each. The owner, 21 Nov 2026: "I agree with the calls."

## 5. Climbing

- Each team changes its bot **one idea at a time** and hands the referee a tag (`red-c<n>`, `blue-c<n>`).
- The referee plays the new tag against the team's current kept version in a **paired ghost match** (decision 6c's paired scoring, used here for a bot against its own last version; red against blue is the "each team's best plays the other's" match in section 6): `league ghost-match --red <new> --blue <current> --field <climbing field>`, the same seeds and the same 7 ghosts per pair, then `league analyze` and `tools/league/proof/check_ghost_match.py`.
- **Keep** the new version only if it places better with a 95% interval that excludes zero. Otherwise the current version stays.
- Size: **[Proposed: 1,000 games (500 pairs)]**. That sees a gain of about 0.17 in mean placement (section 9). A smaller real gain is usually rejected here; the stopping test is where 0.1 is checked.
- A kept version's runs join the climbing field.

## 6. The stopping test: a local maximum

On the reference field, each match sized to see 0.1 in mean placement: **about 2,900 games (1,450 pairs)**, about 19 minutes each on 4 threads (section 9). That size gives a ±0.1 interval, so a neighbour that is really 0.1 better is caught only about half the time; catching it 4 times in 5 takes about 2,900 pairs, double the time (owner's choice, section 11). Up to 10 numbers with a step each way is up to 20 matches, so **a full stopping test takes about 6–8 hours per bot**, plus one match with the bot's most-played tribes left out of the shop:
- **Numbers.** For each of up to 10 numbers the team names up front, one step up and one step down (the steps named up front) don't beat the current version.
- **Ideas.** The team's last 8 ideas, covering economy, tribe choice, board order and each reworked mechanic, were all rejected.
- **Both bots** pass, on overall placement. The test also plays each bot with its most-played tribes left out of the shop (`league ghost-match --without <every unit of those tribes>`, paired with the same games with nothing left out; about 9 minutes), and reports how far it falls and what it ends on. No bot is made to stay in a tribe (section 11).
- **Chance fails.** About 20 comparisons at 95% each means a bot that really is at a local maximum fails about 2 times in 5 by luck. **[Proposed:** a neighbour that beats the current version is replayed once on fresh seeds; it counts only if it beats it again.**]**
- **Saving time. [Proposed:]** a neighbour's match stops at 500 pairs when it is already clearly worse (its interval's best end below zero); only close calls go to full size.
- **The ideas.** Climbing matches see about 0.17, so ideas worth less are rejected there by noise, and "the last 8 ideas were rejected" can be met by noise. **[Proposed:** the 8 ideas are replayed at stopping-test size inside the test, 8 more matches.**]**

**Not getting stuck.** At a bot's first local maximum its team climbs again from 2 different strategies it names; the best of the three is kept, and a bot does not count as passed before these restarts. **One of the two is a bot that scores tiering up against buying each turn, from the game state** (its health, how its board is doing against the lobby, its gold, what the shop shows), in place of a fixed curve. In the 25 Nov strong-field match both bots tiered up by a table and never weighed it. The owner: "fixed rules [in] the bots are pretty poor indeed. We want to force them to be able to be more flexible and adapt to situations" ([note 2026-11-26a](../../design/owner-notes/2026-11-26a-flexible-bots-and-teams-log-reasons.md)). It is kept only if it wins. The teams use different model families, and each team's best plays the other's. Each team's lead changes model family with each new run (section 11). The run ends when both bots have passed the stopping test after their restarts, or the owner stops it.

## 7. The reworked mechanics

For each reworked mechanic (holding reservists, Actives, Mouse pilers, Hand-me-down routing), the referee reports how often the bot uses it, and plays the bot against itself with that mechanic switched off. If switching it off costs nothing, the team hears that its bot isn't using it well.

**Open: how "switched off" is done.** **[Proposed:** each team's bot reads an environment flag per mechanic and never takes that action when it is set; the referee checks with the decision logs that it wasn't taken.**]** The harness can't do this for the bots without new code.

## 8. What goes to whom

- **Balance orchestrator:** every kept version, labelled interim, with what it picks and how it places per tribe, its rework checks, and its card report: the referee runs `tools/league/card_report.sh <match dir> --field <the field it was played on>` on the kept version's match **before the match is pruned** (the fight tests need `records/`; about 13 minutes) and passes on the `card-report/` folder. The report ends by listing marks that are not in the ledger (`docs/workstreams/balance/marks.csv`). For those the referee adds rows and starts one worker with the `card-step` skill, then carries on refereeing; the prune tool refuses a kept version's match while a mark has no row. Each team's own per-card measurements go to balance too, with each kept version. Balance tunes from bots that passed the stopping test; a card the card report marks may be changed before that. Card numbers change only between climbs, or after the referee stops a climb for such a card; then the bots climb again on the new numbers, from where they were, on a new field cut at the new rules.
- **The owner:** a short report each day: versions kept, the gap between the teams, and where each bot stands on the stopping test. Stop and tell the owner only for a card-step page (the same day it is handed over), a confirmed cheat, a harness bug that changes a result, a busy machine, a Codex limit on both models, or the stopping test passed.
- **Balance orchestrator, the teams' reasons:** each team's log of why it did what it did (section 10), with each kept version. Balance reads every kept idea and asks whether it is play the game means to encourage. Where it is not, and it wins, balance finds out whether it is truly the best play (a balance problem) or the bots have stopped at a local maximum, and brings it to the owner ([note 2026-11-26a](../../design/owner-notes/2026-11-26a-flexible-bots-and-teams-log-reasons.md)).
- **The teams:** each other's method summaries after each kept version, as in the league (section 7b), never code or numbers. A team's card measurements go to balance, not to the other team.

## 9. Size, time and disk

Measured 21 Nov on `/data/third-run/field-f82d9c94`, 1,000 games each, 5 threads, `--clock-ms 1000`:

| Match | Mean placement, red minus blue | Spread of the pair difference | ± at 95%, 500 pairs | Pairs to see ±0.1 |
|---|---|---|---|---|
| red-m2 against itself | +0.01 | 1.98 | 0.17 | about 1,510 |
| red-m2 against blue-m2 | −0.80 | 2.80 | 0.25 | about 3,020 |
| red-m2 against itself, 4 threads on cores 2–5 | +0.02 | 1.92 | 0.17 | about 1,420 |

Pairing works: the same bot's two games against the same 7 ghosts correlate at 0.67, so a paired match needs about a third of the games an unpaired one would. Two versions of one bot are like the first row, so the stopping test is sized from it. In ghost play red-m2 beats blue-m2 clearly, the reverse of the league's live matches.

- **Field capacity.** A ghost match never reuses a run within a match, and each seed pair uses 7, so a field of R runs supports about R ÷ 3.5 games per match: 8,000 runs, about 2,280 games (1,140 pairs). That is enough for climbing matches and too few for a stopping-test match, hence the bigger reference field.
- **Time.** 1,000 games of the final bots: 6.4 minutes as a ghost match on 4 threads (7–11 on 5 threads with other work running), 21 minutes as a live match on 5 (8 bots per game instead of 1).
- **Disk.** Today a 1,000-game ghost match writes about 355 MB, and a live match about 0.9 GB. One stopping test is about 25 matches of about 3,000 games, about 27 GB at today's defaults, and the run needs up to 6 (section 11); `/` was 89% full on 21 Nov before the league data was cleared. What a match keeps is the League Data and Storage session's question for the owner; the run follows what the owner picks.

- **The total.** Each bot needs a stopping test at its first maximum and after each of its 2 restarts: up to 6 tests, plus the per-tribe and mechanic-off matches. Run one after another on 4 cores that is roughly **50–70 hours per balance round** before any retests, and it repeats after every balance change. The early stop above roughly halves it.

### What a match keeps (approved by the owner, 21 Nov)

The League Data and Storage session's keep list, which the owner approved ("Okay, I approve your recommendations"), applying the owner's rule in section 11. All big output goes on `/data`, never `/`. No `reports.jsonl`. The referee deletes as it goes, not at the end.

After each match, run [`tools/league/analysis/prune_match.py`](../../../tools/league/analysis/README.md#referee-retention) once the reports, decision and any required cut are complete. Use the kind below.

- **Climbing and stopping-test matches** decide only whether a change is kept. Run the decision first (`league analyze`, `check_ghost_match.py`), then keep `summary.json`, `analysis.json`, `timing.json` and a one-line verdict (bot versions, seeds sha, games, mean-place gap, 95% interval, kept or not). Delete the rest at once. **For a kept version, run the card report before deleting, and keep its `card-report/` folder (under 1 MB).** **A kept version's match is cut into the climbing field and verified first**, then its raw files go.
- **Balance-reading matches** (a match the balance orchestrator names as the data for a tuning decision, and the stopping test's tribes-left-out and rework matches until their report is written): keep the raw files gzipped with `--kind reading` until that tuning PR merges or the report is written. Run the card report on it first. Then use `--kind reading-done` to keep the findings, summary, analysis and tables while the build is current.
- **Field-cut matches:** after `bramble-ghosts cut` and `verify` pass, delete `records/` and the raw logs; keep `summary.json`.
- **When a build is old** (its rules hash is no longer on `dev`): one folder per build, at most 2 MB: the findings reports, each reading match's `summary.json`, the per-card, round and tribe tables as CSV, and the stopping-test verdict lines. Everything else for that build goes.

## 10. The team brief (same for both, apart from the colour)

*[To be written into `tools/league/bots/<colour>/THIRD-RUN.md` in each clone once the owner approves.]*

- Your league brief and notes still hold, apart from what this page changes. Your bot carries over as it is: `<colour>-m2`.
- The game is now async: one bot against 7 recorded runs, no shared pool. Read rulebook 2.1.5 and the batch-1 card changes.
- **Your job:** climb. One idea at a time, tagged `<colour>-c<n>`; the referee keeps it only if it beats your current version on the climbing field. Then pass the stopping test (section 6 above), and climb again from 2 different strategies you name.
- Name up front, before your first stopping test: up to 10 numbers and their steps, and your 2 restart strategies.
- Practise with `league::ghostmatch::run_factories` against the climbing field on your one core. Never read the reference field.
- Support a per-mechanic off switch (section 7).
- Card numbers don't change during a climb. The referee may stop a climb for a card change; you then climb on from where you were. Report a port bug at once, with a seed and the actions.
- **Let the bot choose, where it now follows a table.** The owner: "There should be situations where you want to deviate from your normal plans." Tiering is the known case: one of your two restart strategies is a bot that scores tiering up against buying each turn, from the state it is in (section 6). Try it; as with every idea, it is kept only if it wins.
- **Log your reasons** in your `NOTES.md`, as you go: for every idea you try, what it is, why you expected it to win, the result, and whether it was kept. It is for you, so the reasons last across compactions and new sessions, and it goes to balance with each kept version (section 8).
- With each kept version, give the referee your own per-card measurements for balance (any table your tools make of how strong each card is). Your code and your bot's value tables stay yours, and the other team never sees the measurements.
- Workers never run `rm -rf`; each lists the files it made that should go.

## 11. The owner's answers (21 Nov 2026)

The owner, dictated: "I don't think we need to be too sure on the *[probably "stopping test"]*. These are always intended for loose tuning. So lenient is fine. The per tribe results as a report is fine, I guess. Yeah, that's fine. Yep. yep. Agree with the four I think yeah you can use a *[unclear: "nautal"]* family, I guess we can look at that. I guess just the team [lead] can be one family, but they can always call on the other if they want … The match should only keep whatever we need to make balance decisions. And then, once those decisions have been made and we no longer need it, as soon as a match is outdated and the build that the data was generated for is an old build, we should only keep a very small summary, nothing more than a couple of megabytes, right? Like we don't need comprehensive data, just the high-level findings report".

So:
1. **Per-tribe numbers** are a report. Balance tunes from overall placement, and trusts a per-tribe result only for a tribe the bots pick on their own in at least 5% of games.
2. **The stopping test is lenient:** half power, about 1,450 pairs a match, with the fresh-seed replay rule.
3. **Restarts:** a smaller check for each restart climb; the full stopping test only for the best of the three.
4. **After a balance change:** the bots climb on from where they were and pass one stopping test each, without full restarts.
5. **Model families:** each team's lead is one family: red's lead stays on Opus, blue's lead moves to Codex (`gpt-6.2-astra`), continuing from blue's notes. Either lead may call on the other family's helpers.
6. **Disk:** a match keeps only what balance decisions need. Once those decisions are made and the match's build is old, only a high-level findings report stays, a couple of megabytes at most. The League Data and Storage session sets what that means file by file.

**Amended on 26 Nov 2026.** The owner, on the card power session's [proposals](../card-power/proposals.md): "I was happy with all of the proposals so proceed".
- In answer 1, the per-tribe report is replaced; balance still tunes from overall placement. No bot is made to stay in a tribe; the stopping test plays each bot with its most-played tribes left out of the shop and reports how far it falls and what it ends on. The owner, 25 Nov: "I don't think a bot held to each tribe is necessarily a good thing."
- Answer 5 gains a rule: each team's lead changes model family with each new run. The owner, 25 Nov: "I would cycle out the agent family on the bots each new run ... different models will spot different things".

The plan check (a fresh agent, `/plan-interrogate`, 21 Nov) raised these questions and the fixes marked Proposed above; it reproduced the measured numbers in section 9.
