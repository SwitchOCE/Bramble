extends "res://tools/shop_trial/buyer.gd"
## Fresh fields only. Each buyer takes its normal turn before considering
## a final formation change for its Keepsake.

const Choice := preload("res://tools/shop_trial/grove_choice.gd")
const Keepsakes := preload("res://tools/shop_trial/grove_keepsakes.gd")


class Relief:
	extends "res://tools/shop_trial/shift_buyer.gd"

	func _act(action: Dictionary) -> void:
		if action.type == "end_turn":
			for step: Dictionary in Plan.arrange(game, me):
				super(step)
		super(action)


class Compost:
	extends "res://tools/shop_trial/grove_field_buyer.gd"

	func _act(action: Dictionary) -> void:
		if action.type == "end_turn":
			for step: Dictionary in Plan.arrange(game, me):
				super(step)
		super(action)


## Regular buyers can still pass a setup for a stronger unit. Keep the
## specialists' own valuations, sale choices, spell purchases and bench.
func _value(card: UnitDef) -> int:
	var worth := super(card)
	match Keepsakes.chosen(me):
		Keepsakes.CREST:
			if &"mouse_hand_me_down" in card.keywords or card.has_tribe("Mouse"):
				worth += 3
		Keepsakes.HORN:
			if &"taunt" in card.keywords:
				worth += 4
		Keepsakes.SHELL:
			if Choice.Shift.RESERVE in card.keywords:
				worth += 4
		Keepsakes.STANDARD:
			if Choice.Shift.RESERVE in card.keywords and Choice.donor(me, card.attack) != null:
				worth += 4
			for effect: MechanicSpec in card.mechanics:
				if effect.id in [&"pigeon_recruiting_sergeant", &"pigeon_bugler"]:
					worth += 4
	return worth


func _act(action: Dictionary) -> void:
	if action.type == "end_turn":
		for step: Dictionary in arrange(game, me):
			super(step)
	super(action)


static func arrange(session: GameSession, player: PlayerState) -> Array[Dictionary]:
	return Plan.arrange(session, player)


class Plan:
	static func arrange(session: GameSession, player: PlayerState) -> Array[Dictionary]:
		var pick := Keepsakes.chosen(player)
		if pick == Keepsakes.STANDARD:
			return _loan(session, player)
		if pick not in [Keepsakes.HORN, Keepsakes.SHELL]:
			return []
		if pick == Keepsakes.HORN and not Choice.horn_slots(session, player).is_empty():
			return []
		var plan: Array[Dictionary] = []
		var holes := player.empty_slots()
		if holes.is_empty() or pick == Keepsakes.SHELL:
			var spare := _reserve(session, player)
			if spare < 0 and pick == Keepsakes.HORN:
				spare = _small_starter(session, player)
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

	## The hand queue gets first refusal. Otherwise, cover the lead attacker
	## with an officer, lead with a summoner or hold back a natural reservist.
	static func _loan(session: GameSession, player: PlayerState) -> Array[Dictionary]:
		var plan: Array[Dictionary] = []
		var donor: Unit = null
		var officer: Unit = null
		var waiting := Choice.waiting(player)
		if waiting != null:
			donor = Choice.donor(player, Choice.own(waiting))
		else:
			for unit: Unit in player.board_units():
				if (
					unit.has_mechanic(&"pigeon_recruiting_sergeant")
					or unit.has_mechanic(&"pigeon_bugler")
				):
					var attack := session.library.get_card(&"private").attack
					donor = Choice.donor(player, attack, unit)
					if donor != null:
						officer = unit
						break
				if Choice.summons_heir(session, unit):
					donor = unit
					break
			var spare := _reserve(session, player)
			if donor == null and spare >= 0:
				var reserve := player.board[spare]
				donor = Choice.donor(player, Choice.own(reserve), reserve)
				if donor != null:
					plan.append({"type": "to_hand", "slot": spare})
		if donor == null:
			return []
		var front := session.geometry.front[0]
		var at := donor.slot
		if at != front and _free(player, at) and _free(player, front):
			plan.append({"type": "move", "from": at, "to": front})
			at = front
		if officer != null and officer.has_mechanic(&"pigeon_recruiting_sergeant"):
			var from := donor.slot if officer.slot == at else officer.slot
			var behind := session.geometry.behind(at)
			if from not in behind and _free(player, from):
				for to: int in behind:
					if _free(player, to):
						plan.append({"type": "move", "from": from, "to": to})
						break
		return plan

	## Prefer a Guard stepping directly into a gap. Only shift another starter
	## if no Guard can advance directly. Never move a unit off a protected slot.
	static func _clear_path(
		geometry: BoardGeometry, player: PlayerState, space: int, plan: Array[Dictionary]
	) -> Array[Dictionary]:
		var best: Array[Dictionary] = []
		for guard: Unit in player.board_units():
			var post := &"taunt" in player.slots[guard.slot].keywords
			if (
				guard.slot == space
				or (not post and CombatUnit.from_unit(guard, -1, 0).query(Mechanic.Q_TAUNT, 0) == 0)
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
		if (
			unit != null
			and (
				unit.has_mechanic(&"thorn_seed")
				or unit.has_mechanic(&"thorn_grove_hedge")
				or unit.has_mechanic(&"thorn_ivy")
			)
		):
			return false
		return (
			(unit == null or not unit.worked_this_turn)
			and player.slots[slot].renown == 0
			and player.slots[slot].keywords.is_empty()
		)

	static func _reserve(session: GameSession, player: PlayerState) -> int:
		var calls := session.rules.reserve_limit(player)
		if player.board_count() < 5 or calls < 1:
			return -1
		var pick := Keepsakes.chosen(player)
		# A second reservist can clear the Horn's space without forfeiting
		# a fighter. A second loan or extra Molt is impossible.
		if Choice.waiting(player, calls if pick == Keepsakes.HORN else 1) != null:
			return -1
		var spare := -1
		for unit: Unit in player.board_units():
			if not Choice.reserve(unit) or not _free(player, unit.slot):
				continue
			if session.recruit.to_hand_error(player, unit.slot) != "":
				continue
			if pick != Keepsakes.STANDARD:
				return unit.slot
			if spare < 0 or Choice.own(unit) < Choice.own(player.board[spare]):
				spare = unit.slot
		return spare

	## Give up at most a Hopper's worth of stats to make space for the Horn.
	static func _small_starter(session: GameSession, player: PlayerState) -> int:
		var hopper := session.library.get_card(&"hopper")
		for unit: Unit in player.board_units():
			if unit.attack() + unit.health() > hopper.attack + hopper.health:
				continue
			if unit.golden or unit.has_death_effect() or not _free(player, unit.slot):
				continue
			if session.recruit.to_hand_error(player, unit.slot) == "":
				return unit.slot
		return -1
