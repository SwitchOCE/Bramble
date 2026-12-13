# Living Grove · desktop run

**Resumed 14 December.** The owner asked to resume Bramble with a particular focus on sound, texture, UI and balance. The Windows desktop holds `grove-14dec` on `experiment/living-grove`. The original run closed at bedtime. Both existing tasks now reference the new reservation. Their IDs retain the old date. The hourly interval resumed at 09:21 Sydney, with the same Wednesday wind-down at 14:50 and hard stop at 15:30 Sydney on 16 December 2026 (+11).

On 13 December the owner asked for “pretty much continuously with only very, very minimal check-ins from me for the next few days”. Work toward “at least eights on every single one of the criteria”. The owner accepts rework while unavailable to play. Astra leads, delegates bounded work to focused Astra leads and reviews the actual game. Short clips of real gameplay are welcome. No waiting for owner playtests to continue.

**Original window.** Desktop reservation `grove-13dec` on `experiment/living-grove` from 13 December through 16 December 2026 at 15:30 Sydney (+11). Check latest instructions first. [Recovery](resume.md) applies. A closed reservation stays closed. The original wakeups were an hourly continuation at :35 and a final wind-down on Wednesday at 14:50.

- Hourly task `scheduled-task:command:mcp:a1dc0f1e-d161-4db0-a6b9-2c0cbeffe0eb:schedule-task:grove-13dec-lead-work`
- Wind-down `scheduled-task:command:mcp:a1dc0f1e-d161-4db0-a6b9-2c0cbeffe0eb:schedule-task:grove-13dec-finish`

On a stop or early finish disable both tasks with `schedule_task` using their IDs and `enabled=false`. At normal wind-down disable the hourly task. Check for owned jobs, preserve and back up a verified fallback, update [STATUS](../STATUS.md) and close only the matching reservation. If interrupted with dirty files, inspect the diff and live jobs first. Recover known work with its authors, never discard someone else's edits or switch away under a worker.

## How to use the time

Choose the problem most likely to change a player's next move. Start independent work together, reserve shared scripts for one integrator and test competing rules on matching separate copies. Keep going when the first idea fails. Run the ordinary game as well as selected turns. Bring back decisions that changed what someone bought, sold or moved. Look for a credible reason to do the opposite. A stronger board with an obvious purchase is weak evidence for a better game.

Keep the current playable path and the next decision in STATUS. Keep earlier builds intact, especially [Second Shift](resume.md). Use reversible local commits and verified bundles on the Optiplex. No changes to main, release, public posting, spending or permanent design adoption. Share limited resources. The owner values a single build and a minute of actual play over task reports.

## Original review and what would earn an eight

Scores are the outside assessment before the first shop experiment. Do not average them. Judge the current build afresh at meaningful milestones. For a provisional eight require evidence from ordinary play, a competing choice and independent review where applicable. Call out human impressions we still lack. Never translate test counts into enjoyment.

| Area | Start | What to look for |
|---|---:|---|
| Fundamental game concept | 8 | A remembered decision distinctive to Bramble that invites another try. |
| Visual identity | 8.5 | Lead and coloured glass throughout. The eye follows the decision and the payoff. |
| Technical architecture | 8 | One rules outcome shared by play, previews, records and replay. Avoid a permanent second engine in practice. |
| Engineering assurance | 9 | Reproducible play, meaningful negative cases, compatible opponents, clean real-input journeys. |
| Development tooling | 9 | A fast path from a surprising turn to reproducing and changing it. |
| Underlying game systems | 7 | Buying now, saving a pair and investing in the shop each win in recognisable situations. |
| Individual card design | 6 | Distinct jobs, precise timing and reasons to change picks across the pool. |
| Strategic variety | 4 | Several viable mixed builds with different pivots and costs, including late gambles. |
| Moment-to-moment gameplay | 5 provisional | Shopping, moving and watching a chain resolve feel responsive and understandable. Include sound, speed and downtime. |
| UI and information design | 6 | First-time players can see what is legal, who benefits and what just happened without a guide. |
| Opponent experience | 3 | Opponents have legible different plans, create pressure and invite counterplay across runs. |
| Governance for engineering | 8 | Clear ownership, recoverability, verification proportionate to risk. |
| Governance for creative discovery | 4 | Reject seductive failures cheaply and carry the reasons forward. No standing review bureaucracy. |
| Readiness for a broader audience | 3 | A newcomer can start, learn, finish and retry on a clean supported setup without developer knowledge. |
