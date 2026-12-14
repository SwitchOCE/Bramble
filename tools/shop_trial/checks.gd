extends SceneTree
## Small, deterministic checks for the isolated scene. No external card data or ghost files.

const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
var content: GameContent


func _initialize() -> void:
	content = GameContent.load_default()
	var shipping := RecordBuild.identity()
	for turn: int in range(1, 15):
		for tier: int in range(1, 7):
			_check_opening(turn, tier)
	_check_freeze()
	_check_reward(Trial.CONTROL, 3)
	_check_reward(Trial.VISITORS, 3)
	_check_reward(Trial.STAMPED, 2)
	_check_waiting(1, 2)
	_check_waiting(6, 6)
	assert(shipping == RecordBuild.identity())
	assert(Trial.identity(Trial.CONTROL) != Trial.identity(Trial.STAMPED))
	assert(Trial.identity(Trial.CONTROL) != Trial.identity(Trial.VISITORS))
	assert(not content.new_session(3).record_recipe.is_empty())
	print("PASS: 84 shop openings, refresh, freeze, formation, waiting pile, cap, isolation")
	quit()


func _check_opening(turn: int, tier: int) -> void:
	var game := content.new_session(101)
	Trial.install(game, Trial.VISITORS)
	game.round_number = turn
	var p := game.player(0)
	p.tier = tier
	game.recruit.start_turn(p)
	var low := mini(6, ceili(turn / 2.0))
	var trial := game.recruit as Trial
	assert(trial.visitors[0] == [0, 1])
	assert(p.shop_units.size() == 5 and p.shop_spells.size() == 2)
	for i: int in 5:
		var card := content.library.get_card(p.shop_units[i])
		if i < 2:
			assert(card.tier >= low and card.tier <= maxi(low, tier))
		else:
			assert(card.tier <= tier)
		assert(game.rules.unit_price(p, card) == card.tier + 1)
	var before := p.shop_units.duplicate()
	p.gold = 40
	if tier < 6:
		_act(game, {"type": "upgrade"})
		assert(p.shop_units == before)
	_act(game, {"type": "refresh"})
	assert(not trial.visitors.has(0))
	for id: StringName in p.shop_units:
		assert(content.library.get_card(id).tier <= p.tier)


func _check_freeze() -> void:
	for holes: int in 4:
		var game := content.new_session(103)
		Trial.install(game, Trial.VISITORS)
		var trial := game.recruit as Trial
		var p := game.player(0)
		game.round_number = 2
		trial.start_turn(p)
		var original := p.shop_units.duplicate()
		for i: int in holes:
			_act(game, {"type": "buy", "index": [1, 3, 4][i], "target": -1})
		_act(game, {"type": "freeze"})
		game.end_turn(0)
		game.round_number = 3
		trial.start_turn(p)
		assert(trial.visitors[0] == [1, 3].slice(0, mini(holes, 2)))
		for i: int in 5:
			if i in trial.visitors[0]:
				assert(content.library.get_card(p.shop_units[i]).tier == 2)
			elif i != 4 or holes < 3:
				assert(p.shop_units[i] == original[i])
			else:
				assert(content.library.get_card(p.shop_units[i]).tier == 1)


func _check_reward(variant: String, expected: int) -> void:
	var game := content.new_session(4)
	Trial.install(game, variant)
	var p := game.player(0)
	game.start_round()
	for i: int in 2:
		_act(game, {"type": "buy", "index": p.shop_units.find(&"hedgerow-scout"), "slot": i})
	game.finish_round()
	game.start_round()
	assert(p.gold == 8 and game.rules.upgrade_cost(p) == 7)
	_act(game, {"type": "buy", "index": 3})
	assert(p.hand[0].golden and p.hand[1].def.id == UnitLibrary.TRIPLE_REWARD_ID)
	game.finish_round()
	game.start_round()
	_act(game, {"type": "upgrade"})
	_act(game, {"type": "play", "hand": 1})
	_check_choices(p, expected)


func _check_waiting(tier: int, expected: int) -> void:
	var game := content.new_session(5)
	Trial.install(game, Trial.STAMPED)
	game.start_round()
	var p := game.player(0)
	p.tier = tier
	for i: int in 7:
		p.hand.append(game.new_unit(content.library.get_card(&"territorial"), true))
	for i: int in 3:
		p.place(game.new_unit(content.library.get_card(&"hedgerow-scout"), false), i)
	game.recruit._settle(p)
	assert(p.waiting_pile.size() == 1 and p.waiting_pile[0].counter(&"trial_tier") == expected)
	p.tier = 6
	_act(game, {"type": "play", "hand": 6, "slot": 2})
	assert(p.waiting_pile.is_empty() and p.hand[6].def.id == UnitLibrary.TRIPLE_REWARD_ID)
	_act(game, {"type": "play", "hand": 6})
	_check_choices(p, expected)


func _check_choices(p: PlayerState, expected: int) -> void:
	assert(p.discover_options.size() == 3)
	for id: StringName in p.discover_options:
		assert(content.library.get_card(id).tier == expected)


func _act(game: GameSession, action: Dictionary) -> void:
	var reason := game.act(0, action)
	assert(reason == "", "%s: %s" % [action, reason])
