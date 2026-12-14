extends Mechanic
## Barter buys a choice with a starter. The pick joins through the usual
## Discover path, so it's Created and can't buy another step up.

const ID := &"barter"
const CAST := &"core_barter"
const CARD := {
	"id": ID,
	"name": "Barter",
	"kind": "spell",
	"tier": 1,
	"cost": 1,
	"effects": [{"mechanic": CAST}],
	"text": "Trade a starter you bought to Discover a unit 1 tier above it.",
	"reminders":
	[
		"No golden units, tier 6 units or units that worked this turn.",
		"Give up the starter before you choose. No gold, Compost or death effects.",
	],
}


static func install(content: GameContent) -> void:
	content.registry.register(CAST, new())
	content.display[String(CAST)] = {"hidden": true}
	var before := content.library.errors.size()
	content.library.add_cards([CARD], content.registry)
	content.errors.append_array(content.library.errors.slice(before))
	content._card_reminders[String(ID)] = CARD.reminders


static func reward_tier(starter: Unit) -> int:
	return starter.def.tier + 1


## The shop preview, legal actions and the cast all ask for live board UIDs.
## Never spend the Discover stream to check whether the next tier exists.
static func targets(game: GameSession, player: PlayerState) -> Array[int]:
	var choices: Array[int] = []
	if game.config.action_trigger_limit < 1 or game.rules.discover_options(player) < 1:
		return choices
	var available := {}
	for card: UnitDef in game.library.drawable_cards(false):
		if game.unit_odds.weight_of(card.id) > 0:
			available[card.tier] = true
	for unit: Unit in player.board_units():
		if not unit.is_bought() or unit.golden or unit.worked_this_turn or unit.is_spell():
			continue
		var tier := reward_tier(unit)
		if tier <= mini(6, game.config.max_tier) and available.has(tier):
			choices.append(unit.uid)
	return choices


func play_target(_params: MechanicParams) -> Target:
	return Target.FRIENDLY_UNIT


func on_played(ctx: RecruitContext, spell: Unit, target: Unit, _params: MechanicParams) -> void:
	if not ctx.trigger(spell, CAST):
		return
	# A trade vacates the slot without firing sale, Compost or death listeners.
	# The usual post-cast settlement refreshes auras and admits waiting cards.
	var tier := reward_tier(target)
	var slot := target.slot
	ctx.player.remove_from_board(target)
	ctx._log(
		{
			"type": "barter",
			"uid": target.uid,
			"id": String(target.def.id),
			"slot": slot,
			"tier": tier
		},
		spell
	)
	ctx.discover(tier, tier)
