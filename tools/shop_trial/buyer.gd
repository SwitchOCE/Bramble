extends RefCounted
## Fixed purchasing lines for screening only. All changes go through normal game actions.

const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const BOARD := "board"
const LEVELS := "levels"
const PAIRS := "pairs"
const IMMEDIATE := "immediate"
const HOARD := "hoard"
const HOLD := "hold"

var game: GameSession
var me: PlayerState
var line: String
var acts: Array[Dictionary] = []
var stats: Dictionary = {}
var _defer: bool
var _pairs: bool


func take_turn(session: GameSession, player: PlayerState, policy: String) -> void:
	game = session
	me = player
	line = policy
	acts = []
	stats = {
		"turn": game.round_number,
		"levels": 0,
		"rolls": 0,
		"rewards": [],
		"bought": [],
		"visitor_offered": false,
		"visitor_played": false,
		"deferred": false
	}
	_pairs = line in [PAIRS, IMMEDIATE, HOARD] and game.round_number <= 4
	_defer = line == HOARD and _banking()
	_settle()
	if line in [BOARD, HOLD]:
		_buy_best()
	if not _pairs:
		while me.tier < game.config.max_tier:
			var cost := game.rules.upgrade_cost(me)
			if cost > me.gold:
				break
			stats["levels"] += cost
			_act({"type": "upgrade"})
			_defer = line == HOARD and _banking()
			_settle()
	for attempt: int in 4 if _pairs else 1:
		while _buy_best():
			pass
		if _defer and _third_visible():
			_act({"type": "freeze"})
			break
		if attempt >= 3 or not _pairs or me.gold < game.rules.refresh_cost(me):
			break
		stats["rolls"] += game.rules.refresh_cost(me)
		_act({"type": "refresh"})
	stats["passed"] = me.shop_units.duplicate()
	stats["tier"] = me.tier
	_act({"type": "end_turn"})


func _banking() -> bool:
	return line in [PAIRS, HOARD, HOLD] and me.tier < 5 and game.round_number < 8


func _act(action: Dictionary) -> void:
	var reason := game.act(me.id, action)
	acts.append({"action": action, "result": reason})
	assert(reason.is_empty(), "%s %s %s" % [line, action, reason])


func _copies(id: StringName) -> int:
	var count := 0
	for unit: Unit in me.all_cards():
		if unit.def.id == id and not unit.golden:
			count += 1
	return count


func _third_visible() -> bool:
	for id: StringName in me.shop_units:
		if id != PlayerState.NO_CARD and _copies(id) >= 2:
			return true
	return false


func _value(card: UnitDef) -> int:
	return card.attack + card.health


func _strength(unit: Unit) -> int:
	return _value(unit.def) * (2 if unit.golden else 1)


func _weakest(cards: Array[Unit]) -> int:
	var at := -1
	for i: int in cards.size():
		if cards[i] == null or cards[i].is_spell():
			continue
		if at < 0 or _strength(cards[i]) < _strength(cards[at]):
			at = i
	return at


func _buy_best() -> bool:
	var pick := -1
	var best := -1
	var threshold := 0
	if me.empty_slots().is_empty():
		threshold = _strength(me.board[_weakest(me.board)])
	var trial := game.recruit as Trial
	var visitors: Array = [] if trial == null else trial.visitors.get(me.id, [])
	for i: int in me.shop_units.size():
		var id := me.shop_units[i]
		if id == PlayerState.NO_CARD:
			continue
		var card := game.library.get_card(id)
		if i in visitors and card.tier > me.tier:
			stats["visitor_offered"] = true
		if game.rules.unit_price(me, card) > me.gold:
			continue
		var copies := _copies(id) if card.combines else 0
		if _defer and copies >= 2:
			# Only count turns where we could actually afford to form a triple.
			stats["deferred"] = true
			continue
		var rank := _value(card)
		if _pairs and copies > 0:
			rank += copies * 1000
		elif rank <= threshold and copies < 2:
			continue
		if rank > best:
			best = rank
			pick = i
	if pick < 0:
		return false
	if me.hand.size() >= game.rules.hand_limit(me):
		var spare := _weakest(me.hand)
		if spare < 0:
			return false
		_act({"type": "sell", "hand": spare})
		_settle()
		return true
	var owned_before := me.all_cards()
	var chosen := me.shop_units[pick]
	var above := pick in visitors and game.library.get_card(chosen).tier > me.tier
	_act({"type": "buy", "index": pick, "target": -1})
	_settle()
	for unit: Unit in me.board_units():
		if unit.def.id == chosen and unit not in owned_before:
			var bought: Array = stats["bought"]
			bought.append(chosen)
			if above:
				stats["visitor_played"] = true
			break
	return true


func _settle() -> void:
	# Choices and gains can create more choices, including a second triple.
	for step: int in 80:
		if not me.recruit_choices.is_empty():
			var source := me.recruit_choices[0]
			var effect := Recruit.targeted_recruit(source.def, game.registry)
			var targets := Recruit.recruit_targets(me, effect, source)
			_act({"type": "recruit_target", "target": targets[0]})
		elif not me.discover_options.is_empty():
			var best := 0
			for i: int in me.discover_options.size():
				if (
					_value(game.library.get_card(me.discover_options[i]))
					> _value(game.library.get_card(me.discover_options[best]))
				):
					best = i
			var rewards: Array = stats["rewards"]
			rewards.append(game.library.get_card(me.discover_options[best]).tier)
			_act({"type": "pick", "index": best})
		elif not _play_one():
			return
	assert(false, "unsettled buyer choices")


func _play_one() -> bool:
	for i: int in me.hand.size():
		var card := me.hand[i]
		if card.is_spell():
			if card.def.id == UnitLibrary.TRIPLE_REWARD_ID and not _banking():
				_act({"type": "play", "hand": i})
				return true
			continue
		var empty := me.empty_slots()
		if not empty.is_empty():
			_act({"type": "play", "hand": i, "slot": empty[0]})
			return true
		var weakest := _weakest(me.board)
		if _strength(card) > _strength(me.board[weakest]):
			_act({"type": "sell", "slot": weakest})
			return true
	return false
