extends RefCounted
## Project the current Compost only. A sale, Seed or Root can change the next shop.

const Leafmould := preload("res://src/table/leafmould.gd")


static func prepare(state: Dictionary, flow: GameFlow) -> void:
	if not flow.session.registry.has(Leafmould.TAKE):
		return
	var player := flow.human()
	var carts: Array[Unit] = []
	for unit: Unit in player.board_units():
		if unit.has_mechanic(Leafmould.TAKE):
			carts.append(unit)
	var library := flow.session.library
	var pile: CardHeap = player.heaps.get(Leafmould.Compost.HEAP)
	if pile == null:
		pile = CardHeap.new()
	# A card off the board has no place in the collection order yet.
	for raw: Variant in state.shop_units + state.hand:
		var card := CoreUtil.to_dict(raw)
		if card.get("id") == Leafmould.ID:
			var line := _lead(pile, library)
			if not carts.is_empty():
				line += " Carters act in board order."
			_note(card, line)
	if carts.is_empty():
		return
	var roots := _root_cost(state, player, flow.session.geometry)
	var room := flow.session.rules.hand_limit(player) - player.hand.size()
	if flow.session.recruit.gain_waits(player):
		room = 0
	var picks := _project(pile.duplicate_heap(), library, carts, roots, room)
	for i: int in carts.size():
		var card: Dictionary = state.board[carts[i].slot]
		_note(card, picks[i])
		for ability: Dictionary in card.abilities:
			if ability.id == Leafmould.BURY:
				ability.reminder += "\n" + picks[i]
	# An offer belongs to the first Carter in board order, whoever pressed Bury.
	var bury := {"type": "ability", "mechanic": String(Leafmould.BURY)}
	for index: int in RecruitActions.targets(state, bury):
		var offer: Dictionary = state.shop_units[index]
		var after := pile.duplicate_heap()
		after.add(player.shop_units[index], CoreUtil.to_int(offer.tier))
		var lines := _project(after, library, carts, roots, room)
		offer["after_bury"] = "\n".join(lines)


## Only show the result while aiming this ability. Other Briars also have a Bury button.
static func aim(screen: RecruitScreen, card: Dictionary, terms: Dictionary) -> void:
	if terms.has("bury") and Leafmould.BURY in card.get("mechanics", []):
		terms["bury"]["reminder"] = Leafmould.BURY_HINT
	if screen == null or not card.has("after_bury") or not screen.is_aiming():
		return
	if CoreUtil.to_dict(screen._input._aim.want).get("mechanic") != Leafmould.BURY:
		return
	terms["after_bury"] = {"name": "Bury", "words": "After Bury", "reminder": card.after_bury}


static func _note(card: Dictionary, text: String) -> void:
	var sources: Array = card.get("sources", [])
	sources.append(text)
	card["sources"] = sources


static func _lead(heap: CardHeap, library: UnitLibrary) -> String:
	if heap.size() == 0:
		return "No Compost yet."
	var best := library.get_card(StringName(str(heap.highest_except([]).id)))
	return "%d Compost · %s leads." % [heap.size(), best.name]


## Consume a detached heap in the same order as the start-of-turn hooks.
static func _project(
	heap: CardHeap, library: UnitLibrary, carts: Array[Unit], roots: int, room: int
) -> PackedStringArray:
	var lines := PackedStringArray()
	for cart: Unit in carts:
		var line := "Carter %d · " % (lines.size() + 1) if carts.size() > 1 else ""
		var count := heap.size()
		if count < Leafmould.COST:
			line += _lead(heap, library) + " Need %d more." % (Leafmould.COST - count)
		else:
			var names := PackedStringArray()
			for _i: int in 2 if cart.golden else 1:
				names.append(library.get_card(heap.take_highest()).name)
			heap.spend_lowest(Leafmould.COST - names.size())
			line += "%d Compost · Next up, %s." % [count, " and ".join(names)]
			if count - roots < Leafmould.COST:
				line += " Root could stop delivery."
			# Recruit effects and triples can change the room between cards.
			if room <= 0:
				line += " Full hand now."
			elif room == 1:
				line += " 1 space in hand now."
			elif room == 2 and (names.size() > 1 or carts.size() > 1):
				line += " 2 spaces in hand now."
		lines.append(line)
	return lines


## Each unit can spend once, using its cheapest Root. A reserve could enter
## in front of a Hedge even if it doesn't have Root in hand.
static func _root_cost(state: Dictionary, player: PlayerState, geometry: BoardGeometry) -> int:
	var starters := player.board_units()
	var hedge := false
	var total := 0
	for unit: Unit in starters:
		if geometry.is_back(unit.slot) and unit.has_mechanic(&"thorn_grove_hedge"):
			for slot: int in geometry.in_front_of(unit.slot):
				if player.board[slot] != null:
					hedge = true
		total += _root(unit)
	for i: int in player.hand.size():
		var order: int = CoreUtil.to_dict(state.hand[i]).get("shift_order", 0)
		if order > 0 and order <= state.get("reserve_limit", 0):
			total += maxi(1 if hedge else 0, _root(player.hand[i]))
	return total


static func _root(unit: Unit) -> int:
	var root: Dictionary = UnitText.totals_view(unit.hooks()).get("thorn_root", {})
	return CoreUtil.to_int(root.get("cost", 0))
