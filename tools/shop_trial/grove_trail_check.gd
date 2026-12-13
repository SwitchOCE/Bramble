extends SceneTree
## Run unflagged, with --trail, and with --trail --graft. The fixtures supply
## tiers, cash or cards. The retry plays from turn one.

const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Field := preload("res://tools/shop_trial/field.gd")
const Graft := preload("res://tools/shop_trial/grove_graft.gd")
const EMPTY := PlayerState.NO_CARD

var _content := Trial.content_for(Trial.SHIFT)
var _plain := Trial.content_for(Trial.STAMPED)


func _initialize() -> void:
	assert(_draws())
	if Trial.Trail.enabled():
		assert(_buy())
		assert(_level())
		assert(_freeze())
		assert(_triple())
		assert(_take())
		assert(_retry())
	var signature: String = Trial.identity(Trial.SHIFT).rules_hash
	print("PASS Trail enabled=", Trial.Trail.enabled(), " hash=", signature)
	quit()


func _game(tier: int, mode: String = Trial.SHIFT) -> GameSession:
	var content := _content if mode == Trial.SHIFT else _plain
	var game := content.new_session(114)
	Trial.install(game, mode)
	game.player(0).tier = tier
	game.player(0).gold = 100
	game.start_round()
	return game


func _offer(game: GameSession) -> Dictionary:
	var p := game.player(0)
	var state := Trial.economy(game, p)
	assert(state["trail_mode"] and not state.has("offer_slot") and not state.has("offer_price"))
	assert((game.recruit as Trial).partner(p).is_empty())
	assert(not state.has("trail") or not CoreUtil.to_dict(state["trail"]).is_empty())
	return state.get("trail", {})


func _draws() -> bool:
	for tier: int in range(1, 7):
		var game := _game(tier)
		var plain := _game(tier, Trial.STAMPED)
		var p := game.player(0)
		var control := plain.player(0)
		assert(Trial.economy(plain, control).is_empty())
		assert(game.record == null and game.record_recipe.is_empty())
		var state := Trial.economy(game, p)
		if Trial.Trail.enabled():
			var offer := _offer(game)
			assert(offer.is_empty() == (tier not in [3, 4, 5]))
			if not offer.is_empty():
				var lead := game.library.get_card(p.shop_units[offer.slot])
				var card := game.library.get_card(StringName(str(offer.id)))
				assert(card.tier == tier + 1 and card.tier == offer.tier)
				assert(card.name == offer.name and offer.price == game.rules.unit_price(p, card))
				assert(not lead.tribes.is_empty() and not card.tribes.is_empty())
				assert(not Array(lead.tribes).any(card.has_tribe))
		else:
			assert(not state.has("trail_mode") and not state.has("trail"))
			assert(state.has("offer_slot") == (tier in [4, 5]))
		for roll: int in 4:
			assert(p.shop_units == control.shop_units)
			assert(game.act(0, {"type": "refresh"}) == "")
			assert(plain.act(0, {"type": "refresh"}) == "")
			assert(not Trial.economy(game, p).has("trail"))
		assert(game.recruit.shop_rng(p).next_u32() == plain.recruit.shop_rng(control).next_u32())
	return true


func _buy() -> bool:
	var game := _game(3)
	var p := game.player(0)
	var offer := _offer(game)
	var slot: int = offer.slot
	var lead := game.library.get_card(p.shop_units[slot])
	var buy := {"type": "buy", "index": slot, "target": -1}
	p.gold = 0
	var before := RecordState.state_hash(game)
	for action: Dictionary in [buy, {"type": "refresh"}, {"type": "upgrade"}]:
		assert(game.act(0, action) == "not enough gold")
	assert(RecordState.state_hash(game) == before and _offer(game) == offer)
	var cost := game.rules.unit_price(p, lead)
	p.gold = cost
	var start := game.events.size()
	assert(game.act(0, buy) == "")
	assert(p.gold == 0 and p.hand.size() == 1 and p.hand[0].def == lead)
	assert(p.shop_units[slot] == offer.id and _offer(game).is_empty())
	assert(game.act(0, buy) == "not enough gold" and p.shop_units[slot] == offer.id)
	p.gold = offer.price
	assert(game.act(0, buy) == "")
	assert(p.gold == 0 and p.hand.size() == 2 and p.hand[1].def.id == offer.id)
	assert(p.shop_units[slot] == EMPTY and _offer(game).is_empty())
	var paid: Array[int] = []
	for event: Dictionary in game.events.slice(start):
		if event.type == "buy":
			paid.append(event.price)
	assert(paid == [cost, offer.price] and p.hand[0].is_bought() and p.hand[1].is_bought())
	return true


func _level() -> bool:
	var game := _game(2)
	var p := game.player(0)
	assert(game.act(0, {"type": "upgrade"}) == "" and _offer(game).is_empty())
	game = _game(4)
	p = game.player(0)
	var offer := _offer(game)
	var other := (CoreUtil.to_int(offer.slot) + 1) % p.shop_units.size()
	assert(game.act(0, {"type": "buy", "index": other, "slot": 0, "target": -1}) == "")
	var shop := p.shop_units.duplicate()
	assert(game.act(0, {"type": "upgrade"}) == "")
	assert(p.shop_units == shop and _offer(game) == offer)
	assert(game.act(0, {"type": "buy", "index": offer.slot, "slot": 1, "target": -1}) == "")
	shop[offer.slot] = offer.id
	assert(game.act(0, {"type": "upgrade"}) == "")
	return p.tier == 6 and p.shop_units == shop and _offer(game).is_empty()


func _freeze() -> bool:
	for buy_first: bool in [false, true]:
		var game := _game(3)
		var p := game.player(0)
		var offer := _offer(game)
		if buy_first:
			assert(game.act(0, {"type": "buy", "index": offer.slot}) == "")
			assert(p.shop_units[offer.slot] == offer.id)
		var kept := p.shop_units.duplicate()
		assert(game.act(0, {"type": "freeze"}) == "")
		game.end_turn(0)
		assert(_offer(game).is_empty())
		game.finish_round()
		game.start_round()
		assert(kept == p.shop_units and _offer(game).is_empty())
		# Restrict the refill to one Mouse, with one eligible next-tier Briar.
		var pool: Array[UnitDef] = [
			game.library.get_card(&"hedgerow-scout"), game.library.get_card(&"hawthorn-warden")
		]
		game.unit_odds = ShopOdds.create(pool, game.config.unit_weights_by_tier, [])
		assert(game.act(0, {"type": "buy", "index": 2, "target": -1}) == "")
		assert(game.act(0, {"type": "freeze"}) == "")
		game.finish_round()
		game.start_round()
		kept[2] = &"hedgerow-scout"
		assert(p.shop_units == kept and _offer(game).slot == 2)
		assert(_offer(game).id == &"hawthorn-warden")
		game.unit_odds = ShopOdds.create(pool, game.config.unit_weights_by_tier, ["Mouse"])
		game.finish_round()
		game.start_round()
		assert(_offer(game).is_empty())
	return true


func _triple() -> bool:
	var game := _game(4)
	var p := game.player(0)
	var offer := _offer(game)
	var lead := game.library.get_card(p.shop_units[offer.slot])
	for i: int in 2:
		p.hand.append(game.new_unit(lead, false))
	assert(game.act(0, {"type": "buy", "index": offer.slot}) == "")
	assert(p.hand[0].golden and p.hand[1].def.id == UnitLibrary.TRIPLE_REWARD_ID)
	assert(p.shop_units[offer.slot] == offer.id and _offer(game).is_empty())
	assert(game.act(0, {"type": "play", "hand": 0, "slot": 0}) == "")
	assert(Trial.economy(game, p).pending > 0)
	assert(game.act(0, {"type": "upgrade"}) == "")
	return p.shop_units[offer.slot] == offer.id and _offer(game).is_empty()


func _take() -> bool:
	var game := _game(3)
	var p := game.player(0)
	var offer := _offer(game)
	var layer := game.new_unit(game.library.get_card(&"hedge-layer"), false)
	p.place(layer, 0)
	var bury := {"type": "ability", "uid": layer.uid, "mechanic": "thorn_bury_gold"}
	bury["target"] = offer.slot
	assert(game.act(0, bury) == "")
	assert(p.shop_units[offer.slot] == EMPTY and _offer(game).is_empty())
	if Graft.enabled():
		for target: int in [0, 1]:
			game = _game(3)
			p = game.player(0)
			offer = _offer(game)
			assert(offer.slot == 0)
			p.shop_spells[0] = Graft.ID
			assert(game.act(0, {"type": "buy", "spell": true, "index": 0}) == "")
			assert(_offer(game) == offer)
			assert(game.act(0, {"type": "play", "hand": 0, "target": target}) == "")
			assert(p.shop_units[0] == EMPTY and p.shop_units[1] == EMPTY)
			assert(_offer(game).is_empty() and not p.hand[0].is_bought())
	return true


func _retry() -> bool:
	var field := Field.new()
	assert(field.generate(_content, Trial.SHIFT, 1800) == "")
	var first := field.runs[1].id
	assert(field.add_run(_content, Trial.SHIFT, 1800, 1) == "" and field.runs[1].id == first)
	var flow := field.match_game(_content, Trial.SHIFT, 114)
	for turn: int in range(1, 5):
		flow.start_round()
		if turn in [2, 3]:
			assert(flow.act({"type": "upgrade"}) == "")
		if turn < 4:
			flow.finish_round()
	var offer := _offer(flow.session)
	for i: int in 2:
		assert(flow.act({"type": "buy", "index": offer.slot, "target": -1}) == "")
	var retry := field.match_game(_content, Trial.SHIFT, 114)
	assert(retry.repeat_before(flow.turns, 4) == "")
	retry.start_round()
	assert(_offer(retry.session) == offer)
	for action: Dictionary in flow.turns[-1]:
		assert(retry.act(action) == "")
	assert(RecordState.state_hash(retry.session) == RecordState.state_hash(flow.session))
	assert(retry.finish_round() == flow.finish_round())
	field.signature = Trial.identity(Trial.STAMPED).rules_hash
	return field.match_game(_content, Trial.SHIFT, 114) == null
