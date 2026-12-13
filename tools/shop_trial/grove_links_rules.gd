extends RefCounted
## A shop hover asks who could work together. A drag asks only about this drop.
## No fight roll, purchase, heap creation or allocation of a session unit ID.

const Compost := preload("res://src/content/thorn/lib/compost_rules.gd")
const HEDGE := &"thorn_grove_hedge"
const COLOURS := &"pigeon_shift_colours"
const MOLT := &"locust_molt"
const SEED := &"thorn_seed"
const ROOT := &"thorn_root"
const NO_ROOT := 999999


static func preview(
	flow: GameFlow, state: Dictionary, zone: String, index: int, drop: int
) -> Dictionary:
	var game := flow.session
	var player := flow.human()
	var unit: Unit
	var want: Dictionary
	match zone:
		"shop":
			if RecruitDuplicates.marks(state)["shop"][index] == RecruitDuplicates.Mark.TRIPLE:
				return {}
			var card := game.library.get_card(player.shop_units[index])
			unit = Unit.create(card, -1, false, game.registry, game.config.stat_max)
			want = {"type": "buy", "spell": false, "index": index}
		"hand":
			unit = player.hand[index]
			want = {"type": "play", "hand": index}
		"board":
			unit = player.board[index]
			# An occupied board swap moves a second unit. Don't mark its old position.
			if drop < 0 or player.board[drop] != null:
				return {}
			want = {"type": "move", "from": index}
		_:
			return {}
	var places := _places(game, player, state, want, drop)
	if places.is_empty() or unit.is_spell():
		return {}
	return _links(game.geometry, player, unit, places, drop)


static func _places(
	game: GameSession, player: PlayerState, state: Dictionary, want: Dictionary, drop: int
) -> Array[int]:
	var out: Array[int] = []
	if drop >= 0:
		want["to" if want.type == "move" else "slot"] = drop
		if RecruitActions.allows(state, want):
			out.append(drop)
		return out
	# On a full board the player can still buy into hand, then swap. A direct
	# shop drop on an occupied slot buys to hand and never previews that swap.
	for buy: Dictionary in RecruitActions.matching(state, want):
		if buy.has("slot"):
			var slot: int = buy.slot
			if not out.has(slot):
				out.append(slot)
		else:
			for friend: Unit in player.board_units():
				if game.recruit.play_slot_error(player, friend.slot, true) == "":
					out.append(friend.slot)
	return out


static func _links(
	geometry: BoardGeometry, player: PlayerState, unit: Unit, places: Array[int], drop: int
) -> Dictionary:
	var hedge := unit.has_mechanic(HEDGE)
	var has_seed := unit.has_mechanic(SEED)
	var molt := unit.has_mechanic(MOLT)
	var colours := unit.has_mechanic(COLOURS)
	var lethal := unit.has_mechanic(&"venomous") or unit.has_mechanic(&"destroy_killer")
	var show_lender := (drop >= 0 or has_seed or molt or lethal) and _own_root(unit) > 1
	var protected_slots: Array[int] = []
	var lenders: Array[int] = []
	var roots: Array[int] = []
	var neighbours: Array[int] = []
	for friend: Unit in player.board_units():
		if friend == unit or friend.slot == drop:
			continue
		for place: int in places:
			if friend.slot == place:
				continue
			if hedge and friend.slot in geometry.in_front_of(place):
				if _root_cost(friend, unit, player, geometry, place) > 1:
					protected_slots.append(friend.slot)
					break
			if show_lender and friend.has_mechanic(HEDGE):
				if place in geometry.in_front_of(friend.slot):
					lenders.append(friend.slot)
					break
			if has_seed and _root_cost(friend, unit, player, geometry, place) < NO_ROOT:
				roots.append(friend.slot)
				break
			if friend.slot in geometry.neighbours(place):
				var returns := colours and friend.has_mechanic(MOLT)
				if returns or (molt and friend.has_mechanic(COLOURS)):
					neighbours.append(friend.slot)
					break
	var heap: CardHeap = player.heaps.get(Compost.HEAP)
	var cost := "Root costs 1 Compost." if heap != null and heap.size() > 0 else "No Compost yet."
	if not protected_slots.is_empty():
		return _cue(protected_slots, "Can gain Root 1" if drop < 0 else "Root 1", cost)
	if not lenders.is_empty():
		var title := "Root before Molt" if molt else "Root 1"
		if drop < 0 and has_seed:
			title = "In front of the Hedge"
		elif drop < 0:
			title = "Root 1 from the Hedge"
		return _cue(lenders, title, "Seed can pay for Root." if has_seed else cost)
	if not roots.is_empty():
		return _cue(roots, "Seed feeds Root", "Adds Compost on death.")
	if not neighbours.is_empty():
		return _cue(neighbours, "Molt beside the Sergeant", "The slot can earn Renown.")
	return {}


## Read printed/granted Root separately from the Hedge's aura. Moving or
## replacing its source can leave a slot with no Root at all.
static func _root_cost(
	friend: Unit, moving: Unit, player: PlayerState, geometry: BoardGeometry, place: int
) -> int:
	var cost := _own_root(friend)
	for behind: int in geometry.behind(friend.slot):
		var other := player.board[behind]
		if other != null and other != moving and behind != place and other.has_mechanic(HEDGE):
			return mini(cost, 1)
	return cost


static func _own_root(unit: Unit) -> int:
	var cost := NO_ROOT
	for bound: BoundMechanic in unit.mechanics:
		if bound.id == ROOT:
			cost = mini(cost, bound.params.num(&"cost"))
	return cost


static func _cue(slots: Array[int], title: String, detail: String) -> Dictionary:
	return {"slots": slots, "title": title, "detail": detail}
