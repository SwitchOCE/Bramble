---
name: card-step
description: Investigate a specific balance question or run a requested card report on a matching build.
---

# Card power

Start with [the current question](../../../docs/STATUS.md). The daily queue and automatic handoffs are retired. A flagged card is a lead to investigate. The [ledger](../../../docs/workstreams/balance/marks.csv) preserves prior evidence. Leave it alone unless the task calls for a balance pass.

1. State the suspected problem and what would rule it out. Read the [measure definitions](../../../docs/workstreams/card-power/definitions.md). Check the card, its support and what the bots buy when offered.
2. Use recorded runs from the same rules, field, engine and policy. Run `tools/league/card_report.sh <match-dir> --field <field>` before records are removed. For a focused exclusion test, see `tools/league/analysis/card_without_run.py` and `card_without.py`. Match the seeds, repeat the unmodified control to measure noise and skip exclusions for cards no bot buys.
3. Give the strongest case for keeping the card. Compare changing its price or tier, numbers, text or enabler. Show one board where the difference matters. State the limits of the data. Leave unrelated marks parked.
4. For an adopted change, verify the rules hash, [league agreement](../../../tools/league/PORTING.md) and fresh ghost field before release. Recheck the original case. In a balance pass, measure again and report what moved.
