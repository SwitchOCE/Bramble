extends SceneTree
## Trial-only fixtures. Set up the cash and opening shop, then use regular actions.
## A saved level and a new offer are distinct. Reserve counts only towards savings.
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const SCOUT := &"hedgerow-scout"
const SENTRY := &"husk-sentry"
var content := Trial.content_for(Trial.SHIFT)


func _initialize() -> void:
	for tier: int in [4, 5]:
		for test: String in [
			"deploy",
			"hand",
			"sell",
			"retrieve",
			"refresh",
			"neither",
			"latest",
			"neutral",
			"failed",
			"filtered",
			"freeze",
			"triple",
			"level_twice",
			"reserve",
			"reset",
			"swap",
			"frozen",
			"discount"
		]:
			_try(tier, test)
		print("PASS tier ", tier, " -> ", tier + 1, " all 18 cases")
	quit()


func _try(tier: int, test: String) -> void:
	var game := content.new_session(101)
	Trial.install(game, Trial.SHIFT)
	var p := game.player(0)
	p.tier = tier
	p.gold = 120
	game.start_round()
	var trial := game.recruit as Trial
	p.shop_units[0] = &"stag-beetle" if test == "neutral" else SCOUT
	p.shop_units[1] = SENTRY
	if test == "reserve":
		p.shop_units[0] = &"territorial"
		p.place(game.new_unit(content.library.get_card(SENTRY), false), 1)
	if test == "swap":
		p.place(game.new_unit(content.library.get_card(SENTRY), false), 0)
	if test == "discount":
		assert(game.act(0, {"type": "buy", "index": 1, "slot": 3}) == "")
		var old_cost := game.rules.upgrade_cost(p)
		game.finish_round()
		game.start_round()
		assert(game.rules.upgrade_cost(p) == old_cost - 1)
		p.shop_units[0] = SCOUT
	var expected := 0
	if test != "neither":
		var buy := {"type": "buy", "index": 0}
		if test not in ["hand", "swap", "reserve"]:
			buy["slot"] = 0
		assert(game.act(0, buy) == "")
	match test:
		"reserve":
			assert(Trial.economy(game, p)["pending"] == 1)
		"reset":
			game.finish_round()
			game.start_round()
			p.shop_units[0] = PlayerState.NO_CARD
		"frozen":
			assert(game.act(0, {"type": "freeze"}) == "")
		"swap":
			assert(game.act(0, {"type": "play", "hand": 0, "slot": 0, "swap": true}) == "")
		"sell":
			assert(game.act(0, {"type": "sell", "slot": 0}) == "")
		"retrieve":
			assert(game.act(0, {"type": "to_hand", "slot": 0}) == "")
		"refresh":
			assert(game.act(0, {"type": "refresh"}) == "")
		"latest":
			assert(game.act(0, {"type": "buy", "index": 1, "slot": 1}) == "")
			expected = 1
		"filtered":
			game.unit_odds = ShopOdds.create(
				content.library.drawable_cards(false), game.config.unit_weights_by_tier, ["Mouse"]
			)
		"triple":
			for idx: int in [2, 3]:
				p.shop_units[idx] = SCOUT
				assert(game.act(0, {"type": "buy", "index": idx, "slot": idx}) == "")
			assert(p.hand[0].golden)
			assert(game.act(0, {"type": "play", "hand": 0, "slot": 0}) == "")
			assert(p.hand[0].counter(&"trial_tier") == tier + 1)
			expected = 3
		"failed":
			p.gold = 0
			assert(game.act(0, {"type": "upgrade"}) == "not enough gold")
			p.gold = 120
	var units := p.shop_units.duplicate()
	var spells := p.shop_spells.duplicate()
	var before := p.gold
	var cost := game.rules.upgrade_cost(p)
	var qualifies := (
		test
		in [
			"deploy",
			"latest",
			"failed",
			"freeze",
			"triple",
			"level_twice",
			"swap",
			"frozen",
			"discount"
		]
	)
	assert((not trial.partner(p).is_empty()) == qualifies, test)
	var view := Trial.economy(game, p)
	assert(view["offer_slot"] == (expected if qualifies else -1))
	assert(view.has("offer_price") == qualifies)
	assert(game.act(0, {"type": "upgrade"}) == "")
	assert(p.gold == before - cost and p.tier == tier + 1)
	assert(spells == p.shop_spells)
	assert(Trial.economy(game, p)["pending"] == 0 and Trial.economy(game, p)["saved"] == 0)
	if not qualifies:
		assert(units == p.shop_units, test)
		return
	var extra := p.shop_units[expected]
	var card := game.library.get_card(extra)
	assert(card != null and card.tier == tier + 1 and card.tribes.size() > 0)
	assert(not card.has_tribe("Locust" if test == "latest" else "Mouse"))
	units[expected] = extra
	assert(units == p.shop_units)
	if test in ["freeze", "frozen"]:
		var cash := p.gold
		if test == "freeze":
			assert(game.act(0, {"type": "freeze"}) == "")
		assert(p.frozen)
		game.finish_round()
		game.start_round()
		assert(p.shop_units == units and p.gold >= cash)
		assert(trial.partner(p).is_empty())
	elif test == "level_twice" and tier == 4:
		assert(game.act(0, {"type": "upgrade"}) == "")
		assert(units == p.shop_units)
	else:
		var price := game.rules.unit_price(p, card)
		assert(view["offer_price"] == price)
		var money := p.gold
		assert(game.act(0, {"type": "buy", "index": expected, "target": -1}) == "")
		assert(p.gold == money - price and price > 0)
