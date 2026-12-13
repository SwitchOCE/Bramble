extends RefCounted
## Only installed on the Second Shift trial's private copy of GameContent.

const ID := &"second-shift"
const TIER := 3
const CAST := &"trial_second_shift"
const LOAN := &"trial_shift_reserve"
const RESERVE := &"pigeon_reserve"
const WingedGlass := preload("res://tools/shop_trial/shift_spells/winged_glass.gd")
const Graft := preload("res://tools/shop_trial/grove_graft.gd")


static func install(content: GameContent) -> void:
	if Graft.enabled():
		Graft.install(content)
	WingedGlass.install(content, ID)
	# Use the real Reserve rule under a separate grant id. It survives fight snapshots
	# without making a later permanent grant (e.g. Quartermaster) expire with the spell.
	content.registry.register(LOAN, content.registry.get_mechanic(RESERVE))
	content.registry.register(CAST, SecondShift.new())
	content.display[String(LOAN)] = {
		"name": "Reserve",
		"icon": "reserve",
		"reminder": "Next fight only. Steps from your hand into a fallen ally’s slot.",
	}
	content.display[String(CAST)] = {"hidden": true}
	content._card_reminders[String(ID)] = [
		"pigeon_reserve", "In your hand, drag this spell onto a unit."
	]
	var before := content.library.errors.size()
	(
		content
		. library
		. add_cards(
			[
				{
					"id": String(ID),
					"name": "Second Shift",
					"kind": "spell",
					"tier": TIER,
					"cost": 2,
					"offered": false,
					"effects": [{"mechanic": String(CAST)}],
					"text": "Give a unit in your hand Reserve for the next fight.",
				}
			],
			content.registry
		)
	)
	content.errors.append_array(content.library.errors.slice(before))


## Opening shops only. Let every ordinary draw happen first, including the one replaced,
## so the unit offers and the next refresh still use the original shop random stream.
static func offer(player: PlayerState, before: Array[StringName], turn: int) -> void:
	var shop := player.shop_spells
	if player.tier < TIER or turn % 2 == 0 or shop.has(ID):
		return
	for i: int in shop.size():
		if i < before.size() and before[i] != PlayerState.NO_CARD:
			continue
		if shop[i] != PlayerState.NO_CARD:
			shop[i] = ID
			return


static func targets(player: PlayerState) -> Array[int]:
	var choices: Array[int] = []
	for unit: Unit in player.hand:
		if not unit.is_spell() and not unit.has_mechanic(RESERVE) and not loaned(unit):
			choices.append(unit.uid)
	return choices


static func loaned(unit: Unit) -> bool:
	return unit != null and unit.has_mechanic(LOAN)


static func remove_loan(unit: Unit) -> void:
	for bound: BoundMechanic in unit.mechanics:
		if bound.id == LOAN and bound.granted:
			unit.mechanics.erase(bound)
			return


static func expire(player: PlayerState) -> void:
	for unit: Unit in player.all_cards() + player.waiting_pile:
		remove_loan(unit)


static func attach(screen: RecruitScreen) -> void:
	screen._input = HandCast.new(screen, screen._keeper, screen._board, screen._tips as RecruitTips)
	screen._input.reset()


class SecondShift:
	extends Mechanic

	func play_target(_params: MechanicParams) -> Target:
		return Target.FRIENDLY_UNIT

	func on_played(ctx: RecruitContext, spell: Unit, target: Unit, _params: MechanicParams) -> void:
		if ctx.trigger(spell, CAST):
			ctx.give_keyword(target, LOAN, spell)


## Normal spell input only aims at the board. Extend just this spell's drop and click
## handling. RecruitActions still supplies the legal UIDs and lights the eligible cards.
class HandCast:
	extends RecruitInput

	func _drop(pressed: Dictionary, at: Vector2) -> void:
		if pressed["kind"] != "hand" or pressed["card"]["id"] != ID:
			super(pressed, at)
			return
		var index := GlassPieces.as_int(pressed["index"])
		var uid := _hand_unit_at(at)
		if uid >= 0:
			_request({"type": "play", "hand": index, "target": uid}, {"slot": -1})
		elif at.y < _screen.geom("sill"):
			var spell: Dictionary = pressed["card"]
			_cast(index, spell, at)

	func _target_value_at(at: Vector2, kind: String) -> int:
		if is_aiming() and _aim["want"]["type"] == "play":
			var hand: Array = _screen.state["hand"]
			if hand[_aim["want"]["hand"]]["id"] == ID:
				return _hand_unit_at(at)
		return super(at, kind)

	func _hand_unit_at(at: Vector2) -> int:
		# The dragged spell itself can be drawn above its recipient.
		var hand := _screen.targets_of("hand")
		hand.reverse()
		for hit: Dictionary in hand:
			var card: Dictionary = hit["card"]
			var node: Control = hit["node"]
			if not GlassScreen._is_spell(card) and _screen._target_contains(hit, node, at):
				return GlassPieces.as_int(card["uid"])
		return -1
