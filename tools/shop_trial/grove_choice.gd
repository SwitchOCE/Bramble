extends RefCounted
## Each seat has its own bag. Favour a trigger the player can set up with
## what they already own. Never roll the shop, inspect a future turn or rank tribes.

const Keepsakes := preload("res://tools/shop_trial/grove_keepsakes.gd")
const Shift := preload("res://tools/shop_trial/shift_spells.gd")
const TURN := 5


static func offers(game: GameSession, player: PlayerState) -> Array[StringName]:
	var bag: Array[StringName] = []
	bag.assign(Keepsakes.IDS)
	var rng := Rng.derive(game.seed_value, "keepsakes:%d" % player.id)
	rng.shuffle(bag)
	var preferred := &""
	for id: StringName in bag:
		if readiness(game, player, id) > 0:
			preferred = id
			break
	if preferred == &"" and _can_hire_reserve(game, player):
		preferred = Keepsakes.SHELL
	if preferred != &"":
		bag.erase(preferred)
		bag.push_front(preferred)
	bag.resize(2)
	rng.shuffle(bag)
	return bag


## When nothing owned can help, look at the opening shop only. Leave room for
## both purchases. Do not assume a sale, a particular Discover or a refresh.
static func _can_hire_reserve(game: GameSession, player: PlayerState) -> bool:
	if player.board_count() == 0 or Shift.ID not in player.shop_spells:
		return false
	var room := game.rules.hand_limit(player) - player.hand.size()
	var cost := game.rules.spell_price(player, game.library.get_card(Shift.ID))
	if room < 1 or cost > player.gold:
		return false
	if not Shift.targets(player).is_empty():
		return true
	if room >= 2:
		for id: StringName in player.shop_units:
			if id == PlayerState.NO_CARD:
				continue
			var card := game.library.get_card(id)
			if (
				Shift.RESERVE not in card.keywords
				and game.rules.unit_price(player, card) + cost <= player.gold
			):
				return true
	return false


## 2 if the current formation can trigger it, 1 if the player can move an
## existing unit to do so. Ties follow the shuffled order of the offers.
static func readiness(game: GameSession, player: PlayerState, id: StringName) -> int:
	if id == Keepsakes.HORN:
		return _guard(game, player)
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
				if CombatUnit.from_unit(unit, -1, 0).query(Mechanic.Q_RESERVE, 0) > 0:
					if unit.slot < 0 and player.board_count() > 0:
						return 2
					if player.board_count() > 1 and not unit.worked_this_turn:
						best = 1
			Keepsakes.CREST:
				if unit.has_mechanic(&"mouse_hand_me_down"):
					for heir: Unit in cards:
						if heir != unit and not heir.is_spell() and heir.def.has_tribe("Mouse"):
							best = maxi(best, 2 if unit.slot >= 0 and heir.slot >= 0 else 1)
	return best


## CombatUnit.from_unit copies the unit's own Guard. A post grants Guard
## through its slot instead, including when filled by an ordinary unit.
static func horn_slots(game: GameSession, player: PlayerState) -> Array[int]:
	var slots: Array[int] = []
	for slot: int in game.geometry.front:
		var stationed := &"taunt" in player.slots[slot].keywords
		var unit := player.board[slot]
		if unit == null:
			continue
		if stationed or CombatUnit.from_unit(unit, -1, 0).query(Mechanic.Q_TAUNT, 0) > 0:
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
		if (
			not unit.is_spell()
			and (post or CombatUnit.from_unit(unit, -1, 0).query(Mechanic.Q_TAUNT, 0) > 0)
		):
			return 1
	return 0


static func pick(game: GameSession, player: PlayerState, pair: Array[StringName]) -> StringName:
	if pair.is_empty():
		return &""
	var first := readiness(game, player, pair[0])
	var second := readiness(game, player, pair[1])
	if first == 0 and second == 0 and Keepsakes.SHELL in pair and _can_hire_reserve(game, player):
		return Keepsakes.SHELL
	return pair[1] if second > first else pair[0]
