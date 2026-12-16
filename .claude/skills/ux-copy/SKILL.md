---
name: ux-copy
description: "Write or review Bramble card text, keyword reminders, controls, notices and tutorial prompts."
---

# Words on the table

**Write the effect so a player can predict what happens on the first read.** The owner’s aim on 8 November was to “make complicated things simple”. On 16 December, describing Reserve, the owner said “The limit first lets you have it all in one sentence” and “If you can explain it in one sentence, that's amazing.”

Use the natural rhythm of a printed card in Hearthstone or Magic. Read the line aloud. Keep a few extra words when they tell the reader who acts, what changes or how long it lasts. “From hand, fill a slot left open by a friendly death” saves words at the cost of making the reader supply the subject.

## Writing an effect

- Start with what the player sees happen. For a limited trigger, try **the first 2 times … each fight**. Keep the trigger, actor and outcome together. A second sentence earns its place when it makes an exception or alternative easier to understand.
- Lead with the keyword where one applies. Give [separate effects separate lines](../../../docs/design/owner-notes/2026-11-18b-one-effect-per-line.md). A full stop alone doesn't require a new line. Use digits and +2/+1 for Attack/Health.
- Give the same action the same verb. An attack, a hit, a return and a summon can trigger different things. Name the unit again when “it” could refer to either card. Use a familiar keyword to save a sentence if the player can already tell what it means.
- Put the main effect on the card. Use the keyword reminder, a placement preview or a second detail line for a tie, an exception or the exact amount on this board. Keep the rulebook and engine specs exact.

## Examples from the 16 December review

Use these to judge new wording. They are examples of the owner's preferences and drafts based on the discussion. Check the live rule before using a line in the game.

### Limits and timing

**Reserve · the owner's model for a sentence**

> The first 2 times a friendly unit dies each fight, a unit with Reserve from your hand takes its place.

The limit reads as part of the trigger. In play, a death that leaves no vacancy spends no use. A detail line can say “If the slot is already filled, you keep the use.” Check the current limit when Quartermaster is present.

**Charge 2 · explain the number directly**

> This effect can trigger up to 2 times each fight.

“Works this many times, then stops. Refills each fight.” asks the reader to look back at the heading. Put the actual value in the reminder.

**Old Campaigner · one effect, two sentences**

> At the start of your turn, give this slot 1 Renown. If this unit survived the last fight, give it 2 instead.

“Instead” tells the player the total. “2 more” would make it 3.

**Quartermaster · separate the Recruit effect from the ongoing effect**

> Recruit: Give a unit in your hand Reserve.\
> While this unit is alive, Reserve can trigger 1 extra time each fight.

Use the keyword the player just read. “Call a reservist” introduces a second vocabulary for the same action. Keep the condition that can change where the player puts Quartermaster.

### Damage and transfers

**Pile on 2 · say how the damage happens**

> The first 2 times a neighbouring ally attacks each fight, this unit deals damage equal to its Attack to the target first.

“Strike its target first” can sound like a second combat exchange. Direct damage makes the lack of retaliation clear. “Neighbour” recurs in Bramble. On the [staggered board](../../../src/core/board/board_geometry.gd), it includes units beside this one and directly in front or behind. If the range is unfamiliar, show the affected slots or explain it in a reminder. “Neighbouring ally” clarifies the side.

**The Eighth Plague · count the hits**

> After a friendly unit dies, deal damage to a random enemy equal to the number of friendly units that died this fight.

On the fourth friendly death, one enemy takes one hit for 4. “Deal 1 damage to a random enemy for each friendly unit that died” suggests four separate hits, potentially against different targets. Test the sentence on a number bigger than 1.

**Hand-me-down · name the recipient and the source**

> When this unit dies, the nearest friendly Mouse gains Attack equal to this unit’s own Attack for the rest of the fight.

“Own” excludes Renown and borrowed Attack. A preview can name the Mouse and show the amount. For the same sentence pattern, see [Nightbane, Ignited](https://hearthstone.blizzard.com/en-us/battlegrounds/110088-nightbane-ignited) and [Impulsive Trickster](https://hearthstone.blizzard.com/en-gb/battlegrounds/72059-impulsive-trickster/).

**Last Standard · distinguish borrowing from gaining**

> When your first friendly unit dies each fight, the next different unit to take its place borrows its Attack instead of using its own.

A unit with 3 Attack borrowing 8 uses 8, before other bonuses. “Gains 8 Attack” would promise 11. “Different” matters if the fallen unit can return.

**Nurse Log · tell the player what they choose**

> Choose a slot. Next fight, the first 3 deaths in that slot each give neighbouring units +2 Health permanently.

The slot holds the effect as units come and go. “Choose a unit” would suggest the spell moves with it.

### What the player can already see

**Sword-heir · trust familiar terms**

> Squire.\
> After a unit in front of this unit dies, gain its Attack, Health and Fury for the rest of the fight.

“In front” is enough on the card. The placement preview can highlight the units and show the exact gain. Keep “own Attack” and “maximum Health” for the detailed rules when those distinctions matter.

**Dawn Chorus · name what the spell affects**

> Choose a row. At the start of the next fight, trigger that row’s death effects.

The spell stays on the row. The [current drop target](../../../src/table/late_spells.gd) is a unit with a death effect that works without a killer. Show eligible targets while aiming. If the player needs help choosing the row, explain the drop in the targeting cue.

**Lieutenant · explain a shared rule once**

> Start of fight: If this row is full, each unit in it deals damage equal to half its slot’s Renown to the enemy opposite it.

Use “Damage rounds down” in combat help. A slot with 5 Renown deals 2 damage. Keep the convention specific to damage. Sell prices round up.

### When the rule needs a decision

**The Oakfeller · keep the word that changes the outcome**

> If this unit kills an enemy with a normal attack, it attacks again.

“Normal” keeps the extra attack from earning another. “After this unit attacks and kills an enemy, attack again” describes a proposed version that can keep going. Keep that version in design discussion while the [limit](../../../src/content/badger/mechanics/oakfeller.gd) exists.

**Molt · check what the player sees on return.** The owner prefers the permanent gain first and “base Attack and 1 Health” over “plain copy”. That preference gives us the following draft.

> The first time this unit dies each fight, it permanently gains +2/+2 and resurrects with its base Attack and 1 Health.

That sentence predicts 1 Health. [Molt today](../../../src/content/locust/mechanics/molt.gd) also gives the returning unit the bonus, so it appears with 3 Health before other effects. Keep the difference visible during review. A draft for today's outcome is “The first time this unit dies each fight, it resurrects with its base Attack and 1 Health, then permanently gains +2/+2.” Triggering a unit’s death effects alone cannot trigger Molt.

**Sett Sexton · a hard sentence can expose a design problem.** Today each unit in front can earn the permanent bonus twice per fight. Two eligible units can earn four bonuses between them. The owner would consider simplifying the rule. Here is how a shared limit might read.

> Squire.\
> Charge 2: After a unit in front of this one gains Attack from Fury, it permanently gains +2 Attack.

That design would allow only two bonuses in total. Flag the choice for design review. Keep the per-unit limit explicit while it exists.

## Check the wording in play

Check what ships in [content](../../../src/content/) and the [playable table](../../../src/table/). Use the [rulebook](../../../docs/design/rulebook.md) for terminology and check which rules are proposals. The table can replace both card text and [keyword reminders](../../../src/table/shift_clarity.gd). Compare the shop, hand and board wherever the wording changes. Check wrapping at real size, including golden values and hover or tap reminders. Say what you couldn't inspect.

When the owner wants to work through alternatives, offer a few distinct phrasings of the same effect as multiple choices, with the recommended one first and room for dictation. Call out any choice that would change the rule.

## Elsewhere on the table

**Trade Route · an offer and a tutorial have different jobs.** An ordinary shop preview tells the player what a purchase would change. For example, “If you buy Quartermaster, Dirge-singer takes its place in the shop.” Show the price beside Dirge-singer. In a tutorial, let each action happen before giving the next instruction. Start with “Buy Quartermaster for 5 gold.” Once Dirge-singer appears, a player with 4 gold could see “Dirge-singer costs 7 gold. Freeze the shop to save it for next turn.” Freezing before the purchase loses the offer.

- Put flavour in names. Label controls with the action. Explain a blocked move when the screen leaves the reason unclear. Reserve confirmation for irreversible actions and name the consequence and both choices.
- For a prepared shop, teach one move by doing it. Put the cue beside the decision, say what to watch and let it disappear. Leave an ordinary run unguided. See [design judgment](../../../docs/design/judgment.md).
- If available, use `game-text` for general editing and `game-tutorial-design` for teaching sequences. Bramble’s own examples take precedence.
