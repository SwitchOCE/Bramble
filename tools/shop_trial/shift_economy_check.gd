extends SceneTree
## The Scout pair is a real opening. The later checks set up specific inventory and cash.

const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Field := preload("res://tools/shop_trial/field.gd")
const SCOUT := &"hedgerow-scout"
var _content := Trial.content_for(Trial.SHIFT)


func _initialize() -> void:
	assert(_content.errors.is_empty(), str(_content.errors))
	assert(_opening())
	assert(_churn())
	assert(_reserve())
	assert(_best_recruit())
	assert(_cap())
	assert(_isolation())
	print("PASS: Second Shift prices, paid tiers, deployment, Reserve, triples and isolation")
	quit()


func _game(tier: int = 1) -> GameSession:
	var game := _content.new_session(4)
	Trial.install(game, Trial.SHIFT)
	game.player(0).tier = tier
	game.start_round()
	return game


func _pending(game: GameSession) -> int:
	var state := Trial.economy(game, game.player(0))
	var pending: int = state["pending"]
	assert(state.has("recruit") == (pending > 0) and state.has("in_reserve") == (pending > 0))
	return pending


func _next(game: GameSession) -> void:
	game.end_turn(0)
	if game.rules is Trial.ShiftRules:
		assert(_pending(game) == 0)
	game.finish_round()  # Ends all open turns. An already-ended turn must not pay twice.
	game.start_round()


func _opening() -> bool:
	var game := _game()
	var me := game.player(0)
	for i: int in 2:
		assert(game.act(0, {"type": "buy", "index": me.shop_units.find(SCOUT), "slot": i}) == "")
		assert(_pending(game) == 1 and game.rules.upgrade_cost(me) == 8)
	_next(game)
	assert(me.gold == 8 and game.rules.upgrade_cost(me) == 7 and _pending(game) == 0)
	assert(game.act(0, {"type": "buy", "index": me.shop_units.find(SCOUT)}) == "")
	assert(me.hand[0].golden and me.hand[1].counter(&"trial_tier") == 2)
	assert(_pending(game) == 0 and game.act(0, {"type": "upgrade"}) == "not enough gold")
	assert(game.act(0, {"type": "play", "hand": 0, "slot": 0}) == "")
	assert(_pending(game) == 1)
	_next(game)
	assert(game.rules.upgrade_cost(me) == 6)
	assert(game.act(0, {"type": "upgrade"}) == "")
	assert(game.rules.upgrade_cost(me) == 12 and Trial.economy(game, me)["levelled"])
	assert(game.act(0, {"type": "play", "hand": 0}) == "")
	for id: StringName in me.discover_options:
		assert(game.library.get_card(id).tier == 2)
	return true


func _churn() -> bool:
	var game := _game()
	var me := game.player(0)
	assert(game.act(0, {"type": "buy", "index": me.shop_units.find(SCOUT)}) == "")
	assert(_pending(game) == 0)
	assert(game.act(0, {"type": "play", "hand": 0, "slot": 0}) == "")
	assert(_pending(game) == 1)
	assert(game.act(0, {"type": "to_hand", "slot": 0}) == "")
	assert(_pending(game) == 0)
	_next(game)
	assert(game.act(0, {"type": "play", "hand": 0, "slot": 0}) == "")
	assert(_pending(game) == 0)
	assert(game.act(0, {"type": "buy", "index": me.shop_units.find(SCOUT), "slot": 1}) == "")
	assert(_pending(game) == 1)
	assert(game.act(0, {"type": "sell", "slot": 1}) == "")
	assert(game.act(0, {"type": "refresh"}) == "")
	assert(_pending(game) == 0)
	_next(game)
	assert(game.rules.upgrade_cost(me) == 8)
	return true


func _reserve() -> bool:
	var game := _game(3)
	var me := game.player(0)
	me.shop_units[0] = &"husk-sentry"
	assert(game.act(0, {"type": "buy", "index": 0}) == "")
	assert(game.act(0, {"type": "buy", "spell": true, "index": 0}) == "")
	assert(game.act(0, {"type": "play", "hand": 1, "target": me.hand[0].uid}) == "")
	assert(_pending(game) == 0)  # No ally could call the reservist.
	me.place(game.new_unit(game.library.get_card(SCOUT), false), 0)
	assert(_pending(game) == 1)
	for i: int in game.rules.reserve_limit(me):
		me.hand.push_front(game.new_unit(game.library.get_card(&"territorial"), false))
	assert(_pending(game) == 0)  # Outside the available calls.
	assert(game.act(0, {"type": "sell", "hand": 0}) == "")
	assert(_pending(game) == 1)
	_next(game)
	assert(game.rules.upgrade_cost(me) == 15 and _pending(game) == 0)
	return true


func _best_recruit() -> bool:
	var game := _game(4)
	var me := game.player(0)
	me.gold = 100
	me.shop_units[0] = SCOUT
	me.shop_units[1] = &"husk-sentry"
	me.shop_units[2] = &"home-guard"
	me.shop_units[3] = &"armsbearer"
	for i: int in 2:
		assert(game.act(0, {"type": "buy", "index": i, "slot": i}) == "")
		assert(_pending(game) == 1 and Trial.economy(game, me)["recruit"] == "Hedgerow Scout")
	# A better Reserve saving can coexist with an offer from a different board unit.
	assert(game.act(0, {"type": "buy", "index": 2}) == "")
	var state := Trial.economy(game, me)
	assert(state["recruit"] == "Home Guard" and state["in_reserve"] and state["pending"] == 2)
	assert(state["offer_slot"] == 1)
	assert(game.act(0, {"type": "buy", "index": 3, "slot": 2}) == "")
	state = Trial.economy(game, me)
	assert(state["recruit"] == "Armsbearer" and not state["in_reserve"] and state["pending"] == 2)
	assert(game.act(0, {"type": "sell", "slot": 2}) == "")
	assert(Trial.economy(game, me)["recruit"] == "Home Guard")
	_next(game)
	assert(game.rules.upgrade_cost(me) == 17 and _pending(game) == 0)
	me.shop_units[0] = SCOUT
	assert(game.act(0, {"type": "buy", "index": 0, "slot": 2}) == "")
	_next(game)
	# One gold of room remains. The source and the displayed amount must agree.
	me.shop_units[0] = &"armsbearer"
	assert(game.act(0, {"type": "buy", "index": 0, "slot": 3}) == "")
	assert(_pending(game) == 1 and Trial.economy(game, me)["recruit"] == "Armsbearer")
	_next(game)
	assert(game.rules.upgrade_cost(me) == 15 and _pending(game) == 0)
	return true


func _cap() -> bool:
	var game := _game(3)
	var me := game.player(0)
	me.gold = 120
	for i: int in 2:
		me.shop_units[0] = &"armsbearer"
		assert(game.act(0, {"type": "buy", "index": 0, "slot": i}) == "")
		assert(_pending(game) == 2)
		_next(game)
	assert(game.rules.upgrade_cost(me) == 12)
	me.shop_units[0] = &"home-guard"
	assert(game.act(0, {"type": "buy", "index": 0}) == "")
	assert(_pending(game) == 0)
	var cash := me.gold
	for price: int in [12, 19, 26]:
		assert(game.rules.upgrade_cost(me) == price)
		assert(game.act(0, {"type": "upgrade"}) == "")
		cash -= price
		assert(me.gold == cash and _pending(game) == 0)
	assert(game.rules.upgrade_cost(me) == -1 and Trial.economy(game, me)["max_tier"])
	_next(game)
	assert(game.rules.upgrade_cost(me) == -1 and _pending(game) == 0)
	return true


func _isolation() -> bool:
	var ordinary := Trial.content_for(Trial.STAMPED)
	var field := Field.new()
	assert(not field.add_run(ordinary, Trial.SHIFT, 700, 1).is_empty())
	assert(not field.add_run(_content, Trial.STAMPED, 700, 1).is_empty())
	assert(Trial.identity(Trial.SHIFT) != Trial.identity(Trial.STAMPED))
	var game := ordinary.new_session(4)
	Trial.install(game, Trial.STAMPED)
	game.start_round()
	_next(game)
	assert(Trial.economy(game, game.player(0)).is_empty())
	assert(game.rules.upgrade_cost(game.player(0)) == 7)
	return true
