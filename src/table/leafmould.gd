extends Mechanic
## Play's Leafmould Carter spends the same Compost that Root uses during the fight.

const Compost := preload("res://src/content/thorn/lib/compost_rules.gd")
const ID := &"leafmould-carter"
const TAKE := &"thorn_carter"
const BURY := &"thorn_carter_bury"
const COST := 3
const BURY_HINT := "Once a turn, put a shop unit in your Compost for free."
const CARD := {
	"id": ID,
	"effects": [{"mechanic": BURY}, {"mechanic": TAKE, "cost": COST, "copies": 1}],
	"text": "Bury.\nAt the start of your turn, spend {cost} Compost to take its highest-tier unit.",
	"golden_text":
	"Bury.\nAt the start of your turn, spend {cost} Compost to take its {copies} highest-tier units.",
	"reminders":
	[
		"Only starters collect. Root can spend Compost first.",
		"Take plain copies into hand. Newest wins ties.",
		"Pay the rest from the lowest tier, oldest first.",
	],
}


static func install(content: GameContent) -> void:
	content.registry.register(TAKE, new())
	content.registry.register(BURY, Bury.new())
	content.display[String(TAKE)] = {"hidden": true}
	content.display[String(BURY)] = {
		"name": "Bury",
		"icon": "bury",
		"reminder": BURY_HINT,
	}
	# Keep the original card's place in the draw order, art, tier and stats.
	var replacement := UnitLibrary.new()
	replacement.add_cards([CARD], content.registry)
	content.errors.append_array(replacement.errors)
	if not replacement.has(ID):
		return
	var card := content.library.get_card(ID)
	var fresh := replacement.get_card(ID)
	card.mechanics = fresh.mechanics
	card.text = fresh.text
	card.golden_text = fresh.golden_text
	card.reminders = fresh.reminders
	content._card_reminders[String(ID)] = Array(card.reminders)


func param_kinds() -> Dictionary:
	return {"cost": MechanicParams.Kind.THRESHOLD, "copies": MechanicParams.Kind.NUMBER}


func on_start_of_turn(
	ctx: RecruitContext, unit: Unit, report: FightReport, params: MechanicParams
) -> void:
	var pile: CardHeap = ctx.player.heaps.get(Compost.HEAP)
	if report == null or pile == null or pile.size() < params.num(&"cost"):
		return
	if ctx.trigger(unit, TAKE):
		ctx.pay_fight_reward(_collect.bind(ctx, unit, params))


func _collect(ctx: RecruitContext, unit: Unit, params: MechanicParams) -> void:
	# Pay in full before any Recruit hook. The next starter sees what remains.
	var cards: Array[StringName] = []
	for _i: int in params.num(&"copies"):
		cards.append(ctx.heap_take(Compost.HEAP, unit))
	ctx.heap_spend(Compost.HEAP, params.num(&"cost") - cards.size(), unit)
	for id: StringName in cards:
		ctx.give_card(id, unit)


class Bury:
	extends "res://src/content/thorn/lib/bury_base.gd"

	func mechanic_id() -> StringName:
		return BURY
