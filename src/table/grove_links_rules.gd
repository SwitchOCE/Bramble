extends RefCounted
## A shop hover asks who could work together. A drag narrows that to one slot.
## No fight roll, purchase, heap creation or allocation of a session unit ID.

enum Front { IDLE, ACTIVE, FLYING }

const FirstSpells := preload("res://src/table/first_spells.gd")
const Compost := preload("res://src/content/thorn/lib/compost_rules.gd")
const Badger := preload("res://src/content/badger/lib/badger_rules.gd")
const SWORD := &"badger_sword_heir"
const HEDGE := &"thorn_grove_hedge"
const COLOURS := &"pigeon_shift_colours"
const LEADER := &"pigeon_squadron_leader"
const SORTIE := &"pigeon_sortie"
const OVERRUN := &"badger_overrun"
const MOLT := &"locust_molt"
const SEED := &"thorn_seed"
const ROOT := &"thorn_root"
const LEND_HEALTH := &"badger_lend_health"
const LEND_ATTACK := &"badger_lend_attack"
const GROW := &"thorn_grow"
const SELL := -2
const TO_HAND := -3
const NO_ROOT := 999999


static func preview(
	flow: GameFlow, state: Dictionary, zone: String, index: int, drop: int
) -> Dictionary:
	var game := flow.session
	var player := flow.human()
	var unit: Unit
	var want: Dictionary
	if index < 0:
		return {}
	match zone:
		"shop":
			if index >= player.shop_units.size():
				return {}
			var card := game.library.get_card(player.shop_units[index])
			var marks: Array = RecruitDuplicates.marks(state)["shop"]
			if (
				card == null
				or index >= marks.size()
				or marks[index] == RecruitDuplicates.Mark.TRIPLE
			):
				return {}
			unit = Unit.create(card, -1, false, game.registry, game.config.stat_max)
			want = {"type": "buy", "spell": false, "index": index}
			# A shop drop on an ally buys to hand. Show only a possible follow-up
			# here. Save the new numbers for the actual swap from hand.
			if (
				unit.has_mechanic(LEADER)
				and drop >= 0
				and drop in _places(game, player, state, want, -1)
				and player.board[drop] != null
			):
				return _sortie_offer(game.geometry, player, [drop])
		"hand":
			if index >= player.hand.size():
				return {}
			unit = player.hand[index]
			if drop < 0 and not unit.has_mechanic(SWORD):
				return {}
			want = {"type": "play", "hand": index}
		"board":
			if index >= player.board.size():
				return {}
			unit = player.board[index]
			if drop < 0 and unit != null and unit.has_mechanic(SWORD):
				return _sword(game.geometry, player, unit)
			want = {"type": "move", "from": index}
		_:
			return {}
	var places := _places(game, player, state, want, drop)
	if places.is_empty() or unit == null or unit.is_spell():
		return {}
	var proposal := _project(game, player, unit, drop) if drop >= 0 else player
	var cue := _placement(game, player, unit, places, drop, proposal)
	# A board move can change the carried unit's stats even without a link.
	# Use the same refreshed auras as Root, Sortie and loans, including on a swap.
	if zone == "board":
		var landing := proposal.board[drop]
		cue["carried"] = {"attack": landing.attack(), "health": landing.health()}
		var other := proposal.board[index]
		if other != null and index != drop:
			var face := ViewAdapter._unit(flow.content, game, other.view(), other.def, other)
			# Fight snapshots omit the shop's Worked mark.
			face.worked_this_turn = player.board[drop].worked_this_turn
			cue["displaced"] = face
	return cue


static func _placement(
	game: GameSession,
	player: PlayerState,
	unit: Unit,
	places: Array[int],
	drop: int,
	proposal: PlayerState
) -> Dictionary:
	var swap := unit.slot >= 0 and drop >= 0 and player.board[drop] != null
	if drop < 0 and unit.has_mechanic(LEADER):
		return _sortie_offer(game.geometry, player, places)
	if drop < 0 and unit.has_mechanic(SWORD):
		return _sword_offer(game.geometry, player, places, unit.uid < 0)
	if drop >= 0:
		var flight := _sortie_shift(game.geometry, player, proposal, unit, drop)
		if not flight.is_empty():
			return flight
		var spill := _overrun_shift(game.geometry, player, proposal, unit)
		if not spill.is_empty():
			return spill
		var growth := _growth(player, proposal)
		if not growth.is_empty():
			return growth
		if swap:
			var roots := _root_shift(player, proposal)
			if not roots.is_empty():
				return roots
	if unit.has_mechanic(LEND_HEALTH) or unit.has_mechanic(LEND_ATTACK):
		var loan := _loan(game.geometry, proposal.board, unit, places, drop)
		if not loan.is_empty():
			if drop >= 0:
				loan["discs"] = _loan_discs(game.geometry, player, proposal)
			return loan
	if drop >= 0 and unit.has_mechanic(SWORD):
		return _sword(game.geometry, proposal, proposal.board[drop])
	if swap and proposal.board[unit.slot].has_mechanic(SWORD):
		return _sword(game.geometry, proposal, proposal.board[unit.slot])
	# Other links don't move the second unit in a board swap.
	if swap:
		return {}
	return _links(game.geometry, player, unit, places, drop)


## A shelf or hand can offer several different seats. No gift until we know which.
static func _sword_offer(
	geometry: BoardGeometry, player: PlayerState, places: Array[int], shop: bool
) -> Dictionary:
	var slots: Array[int] = []
	var direct := false
	for place: int in places:
		for front: int in geometry.in_front_of(place):
			if player.board[front] == null:
				continue
			direct = direct or player.board[place] == null
			if front not in slots:
				slots.append(front)
	if slots.is_empty():
		return {}
	slots.sort()
	var hint := "Place behind a marked ally."
	if not direct:
		hint = "Buy, then swap into the back row." if shop else "Swap in behind a marked ally."
	return _cue(slots, "Sword-heir can inherit", hint)


## One independent snapshot per ally. Attack gained in the fight can change what
## is inherited later. A golden Sword-heir multiplies both stats but never Fury.
static func _sword(geometry: BoardGeometry, player: PlayerState, heir: Unit) -> Dictionary:
	var times := 0
	for effect: BoundMechanic in heir.hooks():
		if effect.id == SWORD:
			times = effect.params.num(&"times")
			break
	var slots: Array[int] = []
	var shares: Array[String] = []
	for front: int in geometry.in_front_of(heir.slot):
		var ally := player.board[front]
		if ally == null:
			continue
		var copy := CombatUnit.from_unit(ally, -1, 0)
		copy.stats = FirstSpells.opening(ally)
		var attack := copy.stats.own_attack() * times
		var health := copy.stats.own_health() * times
		var fury := Badger.own_fury(copy)
		var bonus := "+%d/+%d" % [attack, health]
		if fury > 0:
			bonus += " · Fury %d" % fury
		slots.append(front)
		shares.append(bonus)
	var when := "If either ally dies now." if slots.size() > 1 else "If this ally dies now."
	var cue := _cue(slots, "Sword-heir’s gain", when)
	if slots.is_empty():
		cue = _cue(slots, "No ally in front", "Place Sword-heir behind one.")
	cue["shares"] = shares
	return cue


static func _sortie_offer(
	geometry: BoardGeometry, player: PlayerState, places: Array[int]
) -> Dictionary:
	var slots: Array[int] = []
	var direct := false
	for place: int in places:
		for front: int in geometry.in_front_of(place):
			var ally := player.board[front]
			if ally == null or ally.has_mechanic(SORTIE):
				continue
			direct = direct or player.board[place] == null
			if front not in slots:
				slots.append(front)
	if slots.is_empty():
		return {}
	slots.sort()
	var hint := "Place behind an ally." if direct else "Buy, then swap from hand."
	return _cue(slots, "Can gain Sortie", hint)


## The keyword doesn't stack. Follow each fighter to its landing slot, even if
## the player lifted the other half of a swap. The numbers show net changes,
## including a second Leader's Attack or a displaced Badger's loan.
static func _sortie_shift(
	geometry: BoardGeometry, player: PlayerState, after: PlayerState, moving: Unit, drop: int
) -> Dictionary:
	var gained: Array[int] = []
	var lost: Array[int] = []
	var kept: Array[int] = []
	var other := player.board[drop] if drop >= 0 else null
	var leader := moving.has_mechanic(LEADER) or (other != null and other.has_mechanic(LEADER))
	for ally: Unit in after.board_units():
		var before := player.find_uid(ally.uid)
		if before == null:
			before = moving  # A new shop card keeps its printed keywords.
		var was := before.has_mechanic(SORTIE)
		var now := ally.has_mechanic(SORTIE)
		if now and not was:
			gained.append(ally.slot)
		elif was and not now:
			lost.append(ally.slot)
		elif leader and now and before.slot == ally.slot and before.attack() != ally.attack():
			kept.append(ally.slot)
	var cue: Dictionary
	if not gained.is_empty():
		var title := "Gain Sortie" if lost.is_empty() else "Sortie moves"
		cue = _cue(gained, title, "Target the back row first.")
		cue["lost"] = lost
	elif not lost.is_empty():
		cue = _cue(lost, "Lose Sortie", "Front Guards can block.")
		cue["loss"] = true
	elif not kept.is_empty():
		cue = _cue(kept, "Keep Sortie", "Target the back row first.")
	else:
		return {}
	if drop != SELL:
		cue["discs"] = _loan_discs(geometry, player, after)
		if gained.is_empty() or lost.is_empty():
			var slots: Array[int] = cue.slots
			cue.title += _attack_change(slots, player, after, moving)
	if drop >= 0 and not gained.is_empty():
		var row := _front_order(geometry, after)
		if Front.ACTIVE in row:
			for slot: int in geometry.front:
				if slot in gained and row[slot] == Front.FLYING:
					cue["flight"] = row
					break
	return cue


## Compare the fighter, not the slot. Printed Overrun and overlapping grants
## keep the keyword even when one source moves away.
static func _overrun_shift(
	geometry: BoardGeometry, player: PlayerState, after: PlayerState, moving: Unit
) -> Dictionary:
	var gained: Array[int] = []
	var lost: Array[int] = []
	for ally: Unit in after.board_units():
		var before := player.find_uid(ally.uid)
		if before == null:
			before = moving
		var was := before.has_mechanic(OVERRUN)
		var now := ally.has_mechanic(OVERRUN)
		if now and not was:
			gained.append(ally.slot)
		elif was and not now:
			lost.append(ally.slot)
	if gained.is_empty() and lost.is_empty():
		return {}
	var cue: Dictionary
	if gained.is_empty():
		cue = _cue(lost, "Lose Overrun", "No spill to the next foe.")
		cue["loss"] = true
	else:
		var title := "Gain Overrun" if lost.is_empty() else "Overrun moves"
		cue = _cue(gained, title, "Excess spills to the next foe.")
		cue["lost"] = lost
	cue["discs"] = _loan_discs(geometry, player, after)
	return cue


## Front slots in board order, not a roll of the fight. Skip an empty slot or
## an ally that can't attack. Count old Sortie as well as the new grants.
static func _front_order(geometry: BoardGeometry, after: PlayerState) -> Array[int]:
	var row: Array[int] = []
	for slot: int in geometry.front:
		var unit := after.board[slot]
		if unit == null or unit.attack() <= 0:
			row.append(Front.IDLE)
			continue
		var fighter := CombatUnit.from_unit(unit, -1, 0)
		fighter.aura_mechanics = unit.aura_mechanics
		if fighter.query(Mechanic.Q_CANT_ATTACK, 0) != 0:
			row.append(Front.IDLE)
		else:
			row.append(Front.FLYING if unit.has_mechanic(SORTIE) else Front.ACTIVE)
	return row


## A carried card can cover the old numbers. Name the net change only
## when the same amount applies to every marked fighter.
static func _attack_change(
	slots: Array[int], player: PlayerState, after: PlayerState, moving: Unit
) -> String:
	var amount := 0
	for slot: int in slots:
		var ally := after.board[slot]
		var before := player.find_uid(ally.uid)
		if before == null:
			before = moving
		if before.attack() == ally.attack():
			return ""
		var change := ally.attack() - before.attack()
		if amount != 0 and amount != change:
			return ""
		amount = change
	return " · %+d Attack" % amount


## Compare each unit's cheapest Root across both boards. Mark the slot where
## it lands, even when the other card in a swap gains or loses protection.
static func _root_shift(player: PlayerState, after: PlayerState) -> Dictionary:
	var gained: Array[int] = []
	var lost: Array[int] = []
	var keeps_root := true
	for unit: Unit in after.board_units():
		var before := player.find_uid(unit.uid)
		var was := _cheapest_root(before.hooks())
		var now := _cheapest_root(unit.hooks())
		if now == 1 and was > 1:
			gained.append(unit.slot)
		elif was == 1 and now > 1:
			lost.append(unit.slot)
			keeps_root = keeps_root and now == 2
	if gained.is_empty() and lost.is_empty():
		return {}
	if gained.is_empty():
		var detail := "Back to Root 2." if keeps_root else "Out of the Hedge’s reach."
		var loss := _cue(lost, "Lose Root 1", detail)
		loss["loss"] = true
		return loss
	var heap: CardHeap = player.heaps.get(Compost.HEAP)
	var cost := "1 Compost per return." if heap != null and heap.size() > 0 else "No Compost yet."
	var cue := _cue(gained, "Gain Root 1" if lost.is_empty() else "Root 1 moves", cost)
	cue["lost"] = lost
	return cue


static func leaving(flow: GameFlow, state: Dictionary, slot: int, drop: int) -> Dictionary:
	var want := {"type": "sell" if drop == SELL else "to_hand", "slot": slot}
	if not RecruitActions.allows(state, want):
		return {}
	var player := flow.human()
	if slot < 0 or slot >= player.board.size() or player.board[slot] == null:
		return {}
	var unit := player.board[slot]
	var after := _project(flow.session, player, unit, drop)
	var flight := _sortie_shift(flow.session.geometry, player, after, unit, drop)
	if not flight.is_empty():
		return flight
	var spill := _overrun_shift(flow.session.geometry, player, after, unit)
	return _growth(player, after) if spill.is_empty() else spill


## Grow is hidden in fight-start stats. Price the link at the current heap, before
## any sale or other effects. Never count the recipient's own printed Grow.
static func _growth(player: PlayerState, after: PlayerState) -> Dictionary:
	var heap: CardHeap = player.heaps.get(Compost.HEAP)
	if heap == null or heap.size() < 2:
		return {}
	var loss := _growth_change(player, after, heap.size(), true)
	return loss if not loss.is_empty() else _growth_change(after, player, heap.size(), false)


## Follow each ally through a shuffle. If they leave, see whether their replacement
## keeps the gift. Show one change, favouring the largest loss.
static func _growth_change(
	source: PlayerState, other: PlayerState, compost: int, loss: bool
) -> Dictionary:
	var slots: Array[int] = []
	var largest := 0
	for ally: Unit in source.board_units():
		var match_unit := other.find_uid(ally.uid)
		if match_unit == null or match_unit.slot < 0:
			match_unit = other.board[ally.slot]
		var change := _given(ally) - _given(match_unit)
		if change <= 0 or change < largest:
			continue
		if change > largest:
			largest = change
			slots.clear()
		slots.append(ally.slot)
	if slots.is_empty():
		return {}
	@warning_ignore("integer_division")
	var amount := largest * (compost / 2)
	var title := ("Lose +%d/+%d" if loss else "Gain +%d/+%d") % [amount, amount]
	if slots.size() > 1:
		title += " each"
	var cue := _cue(slots, title, "Grow at fight start.")
	cue["loss"] = loss
	return cue


static func _given(unit: Unit) -> int:
	return 0 if unit == null else Compost.total(unit.aura_mechanics, GROW, &"amount")


## On hover show possible recipients. On a drop use the same two aura passes as
## the shop, including the new slot's Renown. A loan is not a net stat change
## when the departing unit was also lending.
static func _loan(
	geometry: BoardGeometry, board: Array[Unit], unit: Unit, places: Array[int], drop: int
) -> Dictionary:
	var health := unit.has_mechanic(LEND_HEALTH)
	var stat := "Health" if health else "Attack"
	var slots: Array[int] = []
	var direct := false
	for place: int in places:
		for front: int in geometry.in_front_of(place):
			if board[front] == null:
				continue
			direct = direct or board[place] == null
			if not slots.has(front):
				slots.append(front)
	if slots.is_empty():
		return {}
	if drop < 0:
		slots.sort()
		var hint := "Place behind an ally." if direct else "Buy, then swap from hand."
		return _cue(slots, "Can lend " + stat, hint)
	var lender := board[drop]
	var amount := lender.health() if health else lender.attack()
	var detail := "To both units in front." if slots.size() == 2 else "To the unit in front."
	return _cue(slots, "Lends %d %s" % [amount, stat], detail)


## The destination's Renown and overlapping loans are already in the projected
## shop. A swap can also take Health or Attack away. Compare by identity so a
## lifted card never wears the numbers of the unit taking its place.
static func _loan_discs(
	geometry: BoardGeometry, player: PlayerState, after: PlayerState
) -> Array[Dictionary]:
	var discs: Array[Dictionary] = []
	for slot: int in geometry.front:
		var old := player.board[slot]
		var now := after.board[slot]
		if old == null or now == null or old.uid != now.uid:
			continue
		_add_disc(discs, slot, "attack", old.attack(), now.attack())
		_add_disc(discs, slot, "health", old.health(), now.health())
	return discs


static func _add_disc(
	discs: Array[Dictionary], slot: int, stat: String, before: int, after: int
) -> void:
	if before != after:
		discs.append({"slot": slot, "stat": stat, "value": after, "up": after > before})


static func _project(game: GameSession, player: PlayerState, unit: Unit, drop: int) -> PlayerState:
	var board: Array[Unit] = player.board.duplicate()
	if unit.slot >= 0:
		board[unit.slot] = board[drop] if drop >= 0 else null
	if drop >= 0:
		board[drop] = unit
	var proposal := PlayerState.new()
	proposal.board.resize(board.size())
	# refresh_auras reads the player's sources and writes only to units.
	proposal.slots = player.slots
	proposal.standing = player.standing
	proposal.counters = player.counters
	proposal.heaps = player.heaps
	for i: int in board.size():
		if board[i] != null:
			proposal.board[i] = FightSnapshot.restore_unit(FightSnapshot.unit(board[i]), game, i)
	game.recruit.refresh_auras(proposal)
	return proposal


static func _places(
	game: GameSession, player: PlayerState, state: Dictionary, want: Dictionary, drop: int
) -> Array[int]:
	var out: Array[int] = []
	if drop < 0 and want.type == "move":
		return out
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
	var show_lender := (
		(drop >= 0 or has_seed or molt or lethal) and _cheapest_root(unit.mechanics) > 1
	)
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
	var cost := _cheapest_root(friend.mechanics)
	for behind: int in geometry.behind(friend.slot):
		var other := player.board[behind]
		if other != null and other != moving and behind != place and other.has_mechanic(HEDGE):
			return mini(cost, 1)
	return cost


static func _cheapest_root(hooks: Array[BoundMechanic]) -> int:
	var cost := NO_ROOT
	for bound: BoundMechanic in hooks:
		if bound.id == ROOT:
			cost = mini(cost, bound.params.num(&"cost"))
	return cost


static func _cue(slots: Array[int], title: String, detail: String) -> Dictionary:
	return {"slots": slots, "title": title, "detail": detail}
