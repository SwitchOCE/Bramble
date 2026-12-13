extends "res://tools/shop_trial/buyer.gd"
## Regular buyers can make one last arrangement before committing. The relief
## and compost specialists have their own positioning and bench decisions.

const Choice := preload("res://tools/shop_trial/grove_choice.gd")
const Keepsakes := preload("res://tools/shop_trial/grove_keepsakes.gd")


func _act(action: Dictionary) -> void:
	if action.type == "end_turn":
		for step: Dictionary in arrange(game, me):
			super(step)
	super(action)


static func arrange(session: GameSession, player: PlayerState) -> Array[Dictionary]:
	var pick := Keepsakes.chosen(player)
	if pick not in [Keepsakes.HORN, Keepsakes.SHELL]:
		return []
	if pick == Keepsakes.HORN and not Choice.horn_slots(session, player).is_empty():
		return []
	var plan: Array[Dictionary] = []
	var holes := player.empty_slots()
	if holes.is_empty() or pick == Keepsakes.SHELL:
		var spare := _reserve(session, player)
		if spare < 0:
			return []
		plan.append({"type": "to_hand", "slot": spare})
		if pick == Keepsakes.SHELL:
			return plan
		holes.append(spare)
	var space := -1
	for hole: int in holes:
		if _free(player, hole):
			space = hole
			break
	if space < 0:
		return []
	return _clear_path(session.geometry, player, space, plan)


## Prefer a Guard stepping directly into a gap. Only shift another starter
## if no Guard can advance directly. Never move a unit off a protected slot.
static func _clear_path(
	geometry: BoardGeometry, player: PlayerState, space: int, plan: Array[Dictionary]
) -> Array[Dictionary]:
	var best: Array[Dictionary] = []
	for guard: Unit in player.board_units():
		if (
			guard.slot == space
			or CombatUnit.from_unit(guard, -1, 0).query(Mechanic.Q_TAUNT, 0) == 0
		):
			continue
		if geometry.is_front(guard.slot):
			if space in geometry.behind(guard.slot):
				return plan
			for back: int in geometry.behind(guard.slot):
				if _free(player, back) and best.is_empty():
					best.append({"type": "move", "from": back, "to": space})
		elif _free(player, guard.slot):
			for front: int in geometry.in_front_of(guard.slot):
				if not _free(player, front):
					continue
				var advance := {"type": "move", "from": guard.slot, "to": front}
				if front == space or player.board[front] == null:
					plan.append(advance)
					return plan
				if best.is_empty():
					best.append({"type": "move", "from": front, "to": space})
					best.append(advance)
	if best.is_empty():
		return []
	plan.append_array(best)
	return plan


static func _free(player: PlayerState, slot: int) -> bool:
	var unit := player.board[slot]
	return (
		(unit == null or not unit.worked_this_turn)
		and player.slots[slot].renown == 0
		and player.slots[slot].keywords.is_empty()
	)


static func _reserve(session: GameSession, player: PlayerState) -> int:
	if player.board_count() < 5 or session.rules.reserve_limit(player) < 1:
		return -1
	for unit: Unit in player.hand:
		if (
			not unit.is_spell()
			and CombatUnit.from_unit(unit, -1, 0).query(Mechanic.Q_RESERVE, 0) > 0
		):
			return -1
	for unit: Unit in player.board_units():
		if unit.golden or unit.def.tier > 2 or not _free(player, unit.slot):
			continue
		if unit.attack() + unit.health() > unit.def.attack + unit.def.health:
			continue
		if (
			CombatUnit.from_unit(unit, -1, 0).query(Mechanic.Q_RESERVE, 0) > 0
			and session.recruit.to_hand_error(player, unit.slot) == ""
		):
			return unit.slot
	return -1
