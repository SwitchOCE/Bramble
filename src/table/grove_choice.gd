extends RefCounted
## Each seat has its own bag. Try to offer two plays from this formation or
## this shop. Never roll the shop, inspect a future turn or rank tribes.

const FirstSpells := preload("res://src/table/first_spells.gd")
const Keepsakes := preload("res://src/table/grove_keepsakes.gd")
const Shift := preload("res://src/table/shift_spells.gd")
const TURN := 5


static func offers(game: GameSession, player: PlayerState) -> Array[StringName]:
	var bag: Array[StringName] = []
	bag.assign(Keepsakes.IDS)
	if game.registry.has(Keepsakes.RIBBON):
		bag.append(Keepsakes.RIBBON)
	var rng := Rng.derive(game.seed_value, "keepsakes:%d" % player.id)
	rng.shuffle(bag)
	var pair: Array[StringName] = []
	for id: StringName in bag:
		if readiness(game, player, id) > 0:
			pair.append(id)
	if pair.size() < 2:
		var here := pivots(game, player)
		for id: StringName in bag:
			if id in here and id not in pair:
				pair.append(id)
		for id: StringName in bag:
			if id not in pair:
				pair.append(id)
	pair.resize(2)
	rng.shuffle(pair)
	return pair


## One visible recruit, Second Shift, or both. Budget both the gold and the
## hand space. Don't count triples, a sale, a Discover or a future refresh.
static func pivots(game: GameSession, player: PlayerState) -> Dictionary:
	var here := {}
	var room := game.rules.hand_limit(player) - player.hand.size()
	if room < 1 or player.board_count() == 0:
		return here
	var price := game.rules.spell_price(player, game.library.get_card(Shift.ID))
	var shift := Shift.ID in player.shop_spells and player.gold >= price
	var held := false
	var copies := {}
	var mouse := false
	var gift := false
	for unit: Unit in player.all_cards():
		held = held or unit.def.id == Shift.ID
		# A golden fighter shares the name for Ribbon but cannot form a triple.
		var count := CoreUtil.to_int(copies.get(unit.def.id, 0))
		copies[unit.def.id] = count + int(not unit.golden)
		mouse = mouse or unit.def.has_tribe("Mouse")
		gift = gift or unit.has_mechanic(&"mouse_hand_me_down")
	if shift:
		for uid: int in Shift.targets(player):
			_reserve_pivots(player, own(player.find_uid(uid)), here)
	for id: StringName in player.shop_units:
		if id == PlayerState.NO_CARD or CoreUtil.to_int(copies.get(id, 0)) >= 2:
			continue
		var card := game.library.get_card(id)
		var cost := game.rules.unit_price(player, card)
		if cost > player.gold:
			continue
		if copies.has(id) and game.registry.has(Keepsakes.RIBBON):
			here[Keepsakes.RIBBON] = true
		if &"taunt" in card.keywords and player.empty_slots().size() + room >= 2:
			here[Keepsakes.HORN] = true
		if (gift and card.has_tribe("Mouse")) or (mouse and &"mouse_hand_me_down" in card.keywords):
			here[Keepsakes.CREST] = true
		if (
			held
			or Shift.RESERVE in card.keywords
			or (shift and room >= 2 and cost + price <= player.gold)
		):
			_reserve_pivots(player, card.attack, here)
		for spec: MechanicSpec in card.mechanics:
			if spec.id in [&"pigeon_recruiting_sergeant", &"pigeon_bugler"]:
				if donor(player, game.library.get_card(&"private").attack) != null:
					here[Keepsakes.STANDARD] = true
	return here


static func _reserve_pivots(player: PlayerState, attack: int, here: Dictionary) -> void:
	here[Keepsakes.SHELL] = true
	if donor(player, attack) != null:
		here[Keepsakes.STANDARD] = true


## 2 if the current formation can trigger it, 1 if the player can move an
## existing unit to do so. Ties follow the shuffled order of the offers.
static func readiness(game: GameSession, player: PlayerState, id: StringName) -> int:
	if id == Keepsakes.RIBBON:
		var seen := {}
		for unit: Unit in player.all_cards():
			if unit.is_spell():
				continue
			if seen.has(unit.def.id):
				return int(game.registry.has(id))
			seen[unit.def.id] = true
		return 0
	if id == Keepsakes.HORN:
		return _guard(game, player)
	if id == Keepsakes.STANDARD:
		return _standard(game, player)
	var best := 0
	var cards := player.all_cards()
	if id == Keepsakes.SHELL and player.board_count() > 0 and not Shift.targets(player).is_empty():
		for held: Unit in player.hand:
			if held.def.id == Shift.ID:
				best = 1
	for unit: Unit in cards:
		if unit.is_spell():
			continue
		match id:
			Keepsakes.SHELL:
				if reserve(unit):
					if unit.slot < 0 and player.board_count() > 0:
						return 2
					if (
						player.board_count() > 1
						and game.recruit.to_hand_error(player, unit.slot) == ""
					):
						best = 1
			Keepsakes.CREST:
				if unit.has_mechanic(&"mouse_hand_me_down"):
					for heir: Unit in cards:
						if heir != unit and not heir.is_spell() and heir.def.has_tribe("Mouse"):
							best = maxi(best, 2 if unit.slot >= 0 and heir.slot >= 0 else 1)
	return best


## End-of-turn expiry precedes combat. Neither auras nor Renown are lent.
static func own(unit: Unit) -> int:
	if unit.stats.turn_attack == 0 and not unit.has_mechanic(FirstSpells.SWAP):
		return unit.stats.own_attack()
	return FirstSpells.opening(unit).own_attack()


static func reserve(unit: Unit) -> bool:
	return (
		not unit.is_spell() and CombatUnit.from_unit(unit, -1, 0).query(Mechanic.Q_RESERVE, 0) > 0
	)


static func waiting(player: PlayerState, number: int = 1) -> Unit:
	for unit: Unit in player.hand:
		if reserve(unit):
			number -= 1
			if number <= 0:
				return unit
	return null


static func donor(player: PlayerState, attack: int, except: Unit = null) -> Unit:
	var best: Unit = null
	for unit: Unit in player.board_units():
		var strength := own(unit)
		if unit != except and strength > attack:
			best = unit
			attack = strength
	return best


static func _standard(game: GameSession, player: PlayerState) -> int:
	var best := 0
	var next := waiting(player)
	var spell := false
	for unit: Unit in player.hand:
		spell = spell or unit.def.id == Shift.ID
	for unit: Unit in player.all_cards():
		if unit.is_spell():
			continue
		if unit.slot < 0 and (reserve(unit) or spell) and donor(player, own(unit)) != null:
			best = maxi(best, 2 if next == unit else 1)
		if unit.slot >= 0 and reserve(unit) and game.recruit.to_hand_error(player, unit.slot) == "":
			if donor(player, own(unit), unit) != null:
				best = maxi(best, 1)
		if unit.has_mechanic(&"pigeon_recruiting_sergeant") or unit.has_mechanic(&"pigeon_bugler"):
			var attack := game.library.get_card(&"private").attack
			if donor(player, attack, unit) != null:
				var ready := next == null and _covers(game, player, unit, attack)
				best = maxi(best, 2 if ready else 1)
		if summons_heir(game, unit):
			best = maxi(best, 2 if unit.slot >= 0 else 1)
	return best


static func _covers(game: GameSession, player: PlayerState, unit: Unit, attack: int) -> bool:
	if unit.slot < 0:
		return false
	if unit.has_mechanic(&"pigeon_bugler"):
		return true
	for slot: int in game.geometry.in_front_of(unit.slot):
		var front := player.board[slot]
		if front != null and own(front) > attack:
			return true
	return false


static func summons_heir(game: GameSession, unit: Unit) -> bool:
	if unit.has_mechanic(&"thorn_pip"):
		return own(unit) > game.library.get_card(&"pip").attack * (2 if unit.golden else 1)
	if unit.has_mechanic(&"locust_hoppers_on_death") or unit.has_mechanic(&"locust_brood"):
		return own(unit) > game.library.get_card(&"hopper").attack
	return false


## Combat copies drop auras until the fight rebuilds them. Count Guard
## from Burr Coat as well as printed and conditional Guard.
static func _has_guard(unit: Unit) -> bool:
	return (
		unit.has_mechanic(&"taunt")
		or CombatUnit.from_unit(unit, -1, 0).query(Mechanic.Q_TAUNT, 0) > 0
	)


## A Guard post belongs to the slot, even when the occupant changes.
static func horn_slots(game: GameSession, player: PlayerState) -> Array[int]:
	var slots: Array[int] = []
	for slot: int in game.geometry.front:
		var stationed := &"taunt" in player.slots[slot].keywords
		var unit := player.board[slot]
		if unit == null:
			continue
		if stationed or _has_guard(unit):
			for behind: int in game.geometry.behind(slot):
				if player.board[behind] == null and behind not in slots:
					slots.append(behind)
	return slots


static func _guard(game: GameSession, player: PlayerState) -> int:
	if not horn_slots(game, player).is_empty():
		return 2
	# A free move, swap or return to hand can leave room for a Hopper.
	if (
		player.board_count() == player.board.size()
		and player.hand.size() >= game.rules.hand_limit(player)
	):
		return 0
	var post := false
	for slot: int in game.geometry.front:
		if &"taunt" in player.slots[slot].keywords:
			post = true
			break
	for unit: Unit in player.all_cards():
		if not unit.is_spell() and (post or _has_guard(unit)):
			return 1
	return 0


static func pick(game: GameSession, player: PlayerState, pair: Array[StringName]) -> StringName:
	if pair.is_empty():
		return &""
	var first := readiness(game, player, pair[0])
	var second := readiness(game, player, pair[1])
	if first == 0 and second == 0:
		var here := pivots(game, player)
		if pair[1] in here and pair[0] not in here:
			return pair[1]
	return pair[1] if second > first else pair[0]
