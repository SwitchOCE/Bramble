extends RefCounted
## Practice only. Replace the rules on existing cards in a fresh library.
## Keep the original definitions in place, including their shop order, stats and art.

const GroveCards := preload("res://tools/shop_trial/grove_cards.gd")
const ARRIVALS := "Step in or return: A reservist joins or a unit comes back. Summons don’t count."
const CARDS := [
	{
		"id": "horde-runner",
		"keywords": ["locust_molt", "mouse_hand_me_down"],
		"text": "Molt.\nHand-me-down to the nearest Mouse.",
	},
	{
		"id": "colour-sergeant",
		"effects": [{"mechanic": "pigeon_shift_colours", "amount": 3}],
		"text": "After a neighbour returns or steps in, give its slot {amount} Renown.",
		"reminders": ["renown", ARRIVALS + " The Renown counts from the next fight."],
	},
	{
		"id": "drill-sergeant",
		"effects": [{"mechanic": "mouse_shift_drill", "grant": 1}],
		"text": "Neighbours have Pile on {grant}.",
	},
	{
		"id": "war-drummer",
		"effects": [{"mechanic": "locust_shift_drum", "limit": 2}],
		"text":
		"Charge {limit}: After a friendly unit steps in or returns, trigger its death effect.",
		"reminders": ["charge", ARRIVALS],
	},
]


static func install(content: GameContent) -> void:
	content.registry.register(&"pigeon_shift_colours", Colours.new())
	content.registry.register(&"mouse_shift_drill", Drill.new())
	content.registry.register(&"locust_shift_drum", Drum.new())
	var uses: Dictionary = content.display["core_weasel_uses"]
	content.display["locust_shift_drum_uses"] = uses.duplicate()
	# The book and every fight copy this table. Never edit a saved board during review.
	content.display["venomous"]["reminder"] = "Destroys the first unit it damages each life."
	var replacements := UnitLibrary.new()
	replacements.add_cards(CARDS, content.registry)
	GroveCards.install(content, replacements)
	content.errors.append_array(replacements.errors)
	for id: StringName in replacements.ids():
		var card := content.library.get_card(id)
		var fresh := replacements.get_card(id)
		card.keywords = fresh.keywords
		card.mechanics = fresh.mechanics
		card.text = fresh.text
		card.golden_text = fresh.golden_text
		if not fresh.reminders.is_empty():
			card.reminders = fresh.reminders
			content._card_reminders[String(id)] = Array(card.reminders)


## A return is a separate hook from a step-in. A summoned unit isn't a reservist.
class Reinforcements:
	extends Mechanic

	func on_fight_enter(
		combat: Combat, unit: CombatUnit, entered: CombatUnit, params: MechanicParams
	) -> void:
		if entered.side == unit.side and entered.reservist:
			arrive(combat, unit, entered, params)

	func after_friendly_return(
		combat: Combat, unit: CombatUnit, back: CombatUnit, params: MechanicParams
	) -> void:
		arrive(combat, unit, back, params)

	func arrive(
		_combat: Combat, _unit: CombatUnit, _other: CombatUnit, _params: MechanicParams
	) -> void:
		pass


class Colours:
	extends Reinforcements

	func param_kinds() -> Dictionary:
		return {"amount": MechanicParams.Kind.NUMBER}

	func arrive(
		combat: Combat, unit: CombatUnit, other: CombatUnit, params: MechanicParams
	) -> void:
		if not combat.geometry.neighbours(unit.slot).has(other.slot):
			return
		# The slot earns Renown from the next fight, even if the new occupant died already.
		if combat.trigger(unit, &"pigeon_shift_colours"):
			combat.bridge(unit.side).add_renown(other.slot, params.num(&"amount"), unit)


class Drill:
	extends Mechanic

	func param_kinds() -> Dictionary:
		return {"grant": MechanicParams.Kind.NUMBER}

	func has_aura() -> bool:
		return true

	func aura_grants(
		view: AuraContext, source_slot: int, target_slot: int, params: MechanicParams
	) -> Array[Dictionary]:
		if source_slot < 0 or not view.geometry.neighbours(source_slot).has(target_slot):
			return []
		return [{"mechanic": "mouse_pile_on", "pile_on": params.num(&"grant")}]


class Drum:
	extends Reinforcements
	const ID := &"locust_shift_drum"

	func param_kinds() -> Dictionary:
		return {"limit": MechanicParams.Kind.NUMBER}

	func arrive(
		combat: Combat, unit: CombatUnit, other: CombatUnit, params: MechanicParams
	) -> void:
		if other.is_dead() or not other.has_death_effect():
			return
		var limit := params.num(&"limit")
		if unit.fight_count(ID) >= limit or not combat.trigger(unit, ID):
			return
		# Spend first. A gift can make a Sister attack and call another reservist.
		unit.add_fight_count(ID)
		combat.show_uses(unit, &"locust_shift_drum_uses", limit - unit.fight_count(ID), unit)
		combat.run_death_effects(other)
