extends RefCounted
## One Hand-me-down if the giver died here now. No prediction of attacks or later deaths.

const FirstSpells := preload("res://src/table/first_spells.gd")
const MouseRules := preload("res://src/content/mouse/lib/mouse_rules.gd")


## Run the card's own distribution rule on copies. Capture the gift before any follow-up
## charges (Mother, Hob, Sister) can spend uses, buff another unit or launch an attack.
class Gift:
	extends Combat
	var attack: int = 0
	var heirs: Array[int] = []

	func trigger(_unit: CombatUnit, mechanic_id: StringName) -> bool:
		return mechanic_id == MouseRules.HAND_ME_DOWN

	func buff(
		unit: CombatUnit, amount: int, _health: int, _source: CombatUnit, _permanent: bool = false
	) -> void:
		attack = amount
		heirs.append(unit.slot)

	func repetitions(player: PlayerState) -> int:
		_bridges.append(FightSide.create(self, 0, player, false, geometry.slot_count))
		return side_query(0, Mechanic.Q_DEATH_EFFECT_TIMES, 1)


static func preview(flow: GameFlow, source: int, destination: int) -> Dictionary:
	var board := _proposal(flow, source, destination)
	if board.is_empty():
		return {}
	return _gift(flow, board, destination)


## A dragged heir can redirect someone else's gift, even in a swap. Prefer the largest
## gift newly going to the dragged Mouse. Leave equally good alternatives unmarked.
static func incoming(flow: GameFlow, source: int, destination: int) -> Dictionary:
	var board := _proposal(flow, source, destination)
	if board.is_empty() or source == destination:
		return {}
	var best := -1
	var chosen := {}
	for slot: int in board.size():
		if slot == destination:
			continue
		var gift := _gift(flow, board, slot)
		if gift.is_empty():
			continue
		var before := _gift(flow, flow.human().board, board[slot].slot)
		var previous: Array = before.get("heirs", [])
		var heirs: Array[int] = gift["heirs"]
		# The original slots identify the Mice. A different Mouse may stand in the same slot.
		if heirs.all(func(i: int) -> bool: return previous.has(board[i].slot)):
			continue
		var priority: int = gift["attack"] if destination in heirs and source not in previous else 0
		if priority > best:
			best = priority
			chosen = gift
			chosen["giver"] = slot
		elif priority == best:
			chosen = {}
	return chosen


## Keep the units' own slot fields intact. Only the indices in this copy change.
static func _proposal(flow: GameFlow, source: int, destination: int) -> Array[Unit]:
	if flow == null or flow.session == null or flow.session.players.is_empty():
		return []
	var player := flow.human()
	var geometry := flow.session.geometry
	if not geometry.is_valid(source) or not geometry.is_valid(destination):
		return []
	if not player.alive or player.turn_ended or flow.is_over() or player.board[source] == null:
		return []
	if not player.recruit_choices.is_empty() or not player.discover_options.is_empty():
		return []
	var board: Array[Unit] = player.board.duplicate()
	board[source] = player.board[destination]
	board[destination] = player.board[source]
	return board


static func _gift(flow: GameFlow, board: Array[Unit], slot: int) -> Dictionary:
	var giver := board[slot]
	if giver == null or not giver.has_mechanic(MouseRules.HAND_ME_DOWN):
		return {}

	# Combat removes the giver before distributing, including a dying Bell-ringer.
	var gift := Gift.new()
	gift.geometry = flow.session.geometry
	var survivors: Array[CombatUnit] = []
	survivors.resize(board.size())
	for i: int in board.size():
		var friend := board[i]
		if friend == null or friend == giver:
			continue
		var copy := CombatUnit.from_unit(friend, friend.uid, 0)
		copy.slot = i
		survivors[i] = copy
	gift.sides[0] = survivors
	var dead := CombatUnit.from_unit(giver, giver.uid, 0)
	dead.stats = FirstSpells.opening(giver)
	dead.slot = slot
	dead.gone = true
	MouseRules.hand_me_down(gift, dead)
	if gift.heirs.is_empty():
		return {}
	var result := {"attack": gift.attack, "heirs": gift.heirs}
	# A Sister may die on her extra attack. Only the first gift's recipients are known.
	var times := gift.repetitions(flow.human())
	if times > 1:
		result["times"] = times
	return result
