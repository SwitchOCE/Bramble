extends Mechanic
## The parcel leaves the shop now. Its Recruit and triple checks wait until delivery.

const ID := &"night-mail"
const CAST := &"core_mail"
const PILE := &"core_postbag"


static func install(content: GameContent) -> void:
	content.registry.register(CAST, new())
	content.display[String(CAST)] = {"hidden": true}
	content._card_reminders[String(ID)] = [
		"The unit leaves the shop now. Pay only for the spell.",
		"Higher tiers arrive first. At the same tier, the last unit sent arrives first.",
	]
	var before := content.library.errors.size()
	(
		content
		. library
		. add_cards(
			[
				{
					"id": String(ID),
					"name": "Night Mail",
					"kind": "spell",
					"tier": 3,
					"cost": 3,
					"effects": [{"mechanic": String(CAST)}],
					"text": "Send a shop unit to your hand. It arrives next turn.",
				}
			],
			content.registry
		)
	)
	content.errors.append_array(content.library.errors.slice(before))


## Read in delivery order without creating an empty heap or taking a parcel from the player.
static func pending(game: GameSession, player: PlayerState) -> Array[Dictionary]:
	var parcels: Array[Dictionary] = []
	var pile: CardHeap = player.heaps.get(PILE)
	if pile == null or pile.size() == 0:
		return parcels
	var queue := pile.duplicate_heap()
	while queue.size() > 0:
		var card := game.library.get_card(queue.take_highest())
		parcels.append({"id": card.id, "name": card.name, "tier": card.tier})
	return parcels


func play_target(_params: MechanicParams) -> Target:
	return Target.SHOP_UNIT


func on_played(ctx: RecruitContext, spell: Unit, _target: Unit, _params: MechanicParams) -> void:
	if ctx.trigger(spell, CAST):
		var id := ctx.take_from_shop(ctx.target_index, spell)
		assert(id != PlayerState.NO_CARD)
		ctx.heap_add(PILE, id, spell)
		ctx.add_standing(CAST)


func on_start_of_turn(
	ctx: RecruitContext, _unit: Unit, _report: FightReport, _params: MechanicParams
) -> void:
	var n := ctx.player.heap(PILE).size()
	for _i: int in n:
		if not ctx.trigger(null, CAST):
			break
		var sent := ctx.heap_take(PILE, null)
		ctx.give_card(sent, null)
