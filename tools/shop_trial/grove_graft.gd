extends Mechanic
## Opt-in shop trial. Keep Forage in the draw pool, then change only fresh offers.

const ID := &"graft"
const CAST := &"trial_graft"
const FORAGE := &"sp_forage"


static func enabled() -> bool:
	return OS.get_cmdline_user_args().has("--graft")


static func install(content: GameContent) -> void:
	preload("res://tools/shop_trial/shift_spells/graft_glass.gd").install(content, ID)
	content.registry.register(CAST, new())
	content.display[String(CAST)] = {"hidden": true}
	content._card_reminders[String(ID)] = [
		"Drag Graft onto the unit to keep. The other leaves the shop."
	]
	var forage := content.library.get_card(FORAGE)
	var card := {
		"id": String(ID),
		"name": "Graft",
		"kind": "spell",
		"tier": forage.tier,
		"cost": 6,
		"offered": false,
		"effects": [{"mechanic": String(CAST)}],
		"text": "Take 1 of the 2 leftmost shop units.\nAdd the other’s stats to it.",
	}
	var before := content.library.errors.size()
	content.library.add_cards([card], content.registry)
	content.errors.append_array(content.library.errors.slice(before))


static func offer(player: PlayerState, before: Array[StringName]) -> void:
	for i: int in player.shop_spells.size():
		if i < before.size() and before[i] != PlayerState.NO_CARD:
			continue
		if player.shop_spells[i] == FORAGE:
			player.shop_spells[i] = ID


static func targets(player: PlayerState) -> Array[int]:
	var choices: Array[int] = []
	for i: int in player.shop_units.size():
		if player.shop_units[i] != PlayerState.NO_CARD:
			choices.append(i)
			if choices.size() == 2:
				return choices
	return []


func play_target(_params: MechanicParams) -> Target:
	return Target.SHOP_UNIT


func on_played(ctx: RecruitContext, spell: Unit, _target: Unit, _params: MechanicParams) -> void:
	if not ctx.trigger(spell, CAST):
		return
	var pair := targets(ctx.player)
	var other := pair[1] if ctx.target_index == pair[0] else pair[0]
	var keep := ctx.take_from_shop(ctx.target_index, spell)
	var donor := ctx.take_from_shop(other, spell)
	var stats := ctx.session.library.get_card(donor)
	# A Created gain follows normal Recruit rules. A third copy inherits the bonus
	# once, when the pending triple settles at the end of the cast.
	var joined := ctx.give_card(keep, spell)
	ctx.buff(joined, stats.attack, stats.health, true, spell)
