---
name: ux-copy
description: "Write or review Bramble card text, keyword reminders, controls, notices and tutorial prompts."
---

# Words on the table

**Clear, short wording in the game (owner, 8 Nov).** Card, keyword, tooltip and guide text says the main effect plainly, in as few words as it takes, and uses keywords to save sentences, as Battlegrounds does. It doesn't explain edge cases or anything the mechanic implies. Those go in a second layer (reminder text in smaller italics, on hover or tap; the guide; the rulebook) or stay implied. Purpose: build 6's text was "far too long, far too wordy", and the point of an explanation is to "make complicated things simple", not "to handle every use case". Where it doesn't apply: the rulebook and engine specs, which must stay exact because they are where the edge cases live.

- Check the actual effect in [content](../../../src/content/) and the relevant [table code](../../../src/table/). Match existing trigger names and timing. Use the [rulebook](../../../docs/design/rulebook.md) for terminology and check whether a passage is a proposal.
- Lead with the keyword. Use digits and +2/+1 for Attack/Health. Give [separate effects separate lines](../../../docs/design/owner-notes/2026-11-18b-one-effect-per-line.md). Keep one connected effect together. Inspect wrapping at real card size, including golden values and hover or tap reminders.
- Put flavour in names. Label controls with the action. Explain a blocked move only when the screen leaves the reason unclear. Reserve confirmation for irreversible actions and name the consequence and both choices.
- For a prepared shop, teach one move by doing it. Put the cue beside the decision, say what to watch and let it disappear. Leave an ordinary run unguided. See [design judgment](../../../docs/design/judgment.md).

If available, use `game-text` for general editing and `game-tutorial-design` for teaching sequences. Without them, compare the shortest accurate wording with its neighbours and check what a player can predict before acting. Flag anything you couldn't inspect in play.
