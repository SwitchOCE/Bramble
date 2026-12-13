extends SceneTree
## Run with and without --graft. Compare the natural draws before fixing a shop for casting.

const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Graft := preload("res://tools/shop_trial/grove_graft.gd")
const Shift := preload("res://tools/shop_trial/shift_spells.gd")
const SCOUT := &"hedgerow-scout"
const SENTRY := &"husk-sentry"
const RUNNER := &"territorial"

var _content := Trial.content_for(Trial.SHIFT)


func _initialize() -> void:
	assert(Trial.compatible(_content, Trial.SHIFT))
	assert(_content.registry.errors.is_empty())
	assert(_content.library.has(Graft.ID) == Graft.enabled())
	assert(_offers())
	if Graft.enabled():
		assert(_cast(0))
		assert(_cast(2))
		assert(_few_units())
		assert(_recruit())
		assert(_triple())
	print("PASS Graft enabled=", Graft.enabled(), " hash=", Trial.identity(Trial.SHIFT).rules_hash)
	quit()


func _game(mode: String = Trial.SHIFT) -> GameSession:
	var content := _content if mode == Trial.SHIFT else Trial.content_for(mode)
	var game := content.new_session(114)
	Trial.install(game, mode)
	var me := game.player(0)
	me.tier = 5
	me.gold = 100
	game.start_round()
	return game


func _offers() -> bool:
	var game := _game()
	var plain := _game(Trial.STAMPED)
	assert(not plain.library.has(Graft.ID))
	var me := game.player(0)
	var control := plain.player(0)
	var found := 0
	for roll: int in 16:
		if roll > 0:
			assert(game.act(0, {"type": "refresh"}) == "")
			assert(plain.act(0, {"type": "refresh"}) == "")
		assert(me.shop_units == control.shop_units)
		var expected := control.shop_spells.duplicate()
		if roll == 0:
			expected[0] = Shift.ID
		for i: int in expected.size():
			if expected[i] == Graft.FORAGE:
				found += 1
				if Graft.enabled():
					expected[i] = Graft.ID
		assert(me.shop_spells == expected)
	assert(found > 0)
	assert(game.recruit.shop_rng(me).next_u32() == plain.recruit.shop_rng(control).next_u32())
	# Existing offers stay put, even if the shop already contains a Forage.
	me.shop_spells[0] = Graft.FORAGE
	var frozen := me.shop_spells.duplicate()
	assert(game.act(0, {"type": "freeze"}) == "")
	game.finish_round()
	game.start_round()
	assert(me.shop_spells == frozen)
	return true


func _cast(choice: int) -> bool:
	var game := _game()
	var me := game.player(0)
	me.shop_spells.fill(Graft.ID)
	me.shop_units.assign([SCOUT, PlayerState.NO_CARD, SENTRY, RUNNER, SCOUT])
	var gold := me.gold
	assert(game.act(0, {"type": "buy", "spell": true, "index": 0}) == "")
	assert(gold - me.gold == 6 and Graft.targets(me) == [0, 2])
	var spell := me.hand[0]
	var before := me.view()
	var start := game.events.size()
	for invalid: int in [-1, 1, 3, 4, 5]:
		assert(game.act(0, {"type": "play", "hand": 0, "target": invalid}) != "")
	assert(me.view() == before and game.events.size() == start)
	var cast := {"type": "play", "hand": 0, "slot": -1, "target": choice}
	assert(cast in game.legal_actions(0))
	assert(game.act(0, cast) == "")
	assert(Graft.targets(me) == [3, 4] and me.hand.size() == 1)
	var kept := me.hand[0]
	assert(kept.def.id == (SCOUT if choice == 0 else SENTRY) and not kept.is_bought())
	assert(kept.has_mechanic(&"locust_molt") == (choice == 2))
	assert(kept.has_mechanic(&"mouse_hand_me_down") == (choice == 0))
	var types: Array[String] = []
	for event: Dictionary in game.events.slice(start):
		types.append(event["type"])
	assert(types == ["cast", "trigger", "shop_take", "shop_take", "give_card", "gain", "buff"])
	assert(game.events[start + 2]["source_uid"] == spell.uid)
	assert(game.events[start + 2]["index"] == choice and game.events[start + 6]["uid"] == kept.uid)
	game.finish_round()
	game.start_round()
	var saved := FightSnapshot.restore_unit(FightSnapshot.unit(kept), game)
	var gift := game.library.get_card(SENTRY if choice == 0 else SCOUT)
	assert(saved.stats.perm_attack == gift.attack and saved.stats.perm_health == gift.health)
	gold = me.gold
	assert(game.act(0, {"type": "sell", "hand": 0}) == "")
	assert(me.gold == gold + 1)
	return true


func _few_units() -> bool:
	var game := _game()
	var me := game.player(0)
	me.shop_spells[0] = Graft.ID
	assert(game.act(0, {"type": "buy", "spell": true, "index": 0}) == "")
	me.shop_units.fill(PlayerState.NO_CARD)
	var cast := {"type": "play", "hand": 0, "slot": -1, "target": 0}
	for id: StringName in [PlayerState.NO_CARD, RUNNER]:
		me.shop_units[0] = id
		var before := me.view()
		assert(cast not in game.legal_actions(0))
		assert(game.act(0, cast) != "" and me.view() == before)
	assert(game.act(0, {"type": "refresh"}) == "")
	assert(cast in game.legal_actions(0))
	assert(game.act(0, {"type": "play", "hand": 0, "target": 4}) != "")
	return true


func _recruit() -> bool:
	var game := _game()
	var me := game.player(0)
	me.shop_spells[0] = Graft.ID
	me.shop_units.assign([SCOUT, &"quartermaster", RUNNER, SENTRY, SCOUT])
	assert(game.act(0, {"type": "buy", "spell": true, "index": 0}) == "")
	assert(game.act(0, {"type": "buy", "index": 0}) == "")
	assert(game.act(0, {"type": "buy", "index": 3}) == "")
	assert(Graft.targets(me) == [1, 2])
	assert(game.act(0, {"type": "play", "hand": 0, "target": 1}) == "")
	assert(me.recruit_choices == [me.hand[2]])
	assert(game.act(0, {"type": "recruit_target", "target": me.hand[1].uid}) == "")
	assert(me.hand[1].has_mechanic(Shift.RESERVE) and not me.hand[0].has_mechanic(Shift.RESERVE))
	return true


func _triple() -> bool:
	var game := _game()
	var me := game.player(0)
	me.shop_spells[0] = Graft.ID
	me.shop_units.assign([SENTRY, SCOUT, RUNNER, SCOUT, SCOUT])
	for index: int in [3, 4]:
		assert(game.act(0, {"type": "buy", "index": index}) == "")
	assert(game.act(0, {"type": "buy", "spell": true, "index": 0}) == "")
	assert(game.act(0, {"type": "play", "hand": 2, "target": 1}) == "")
	var golden := me.hand[0]
	assert(golden.golden and golden.def.id == SCOUT and golden.bought_copies == 2)
	assert(me.hand[1].def.id == UnitLibrary.TRIPLE_REWARD_ID)
	var gift := game.library.get_card(SENTRY)
	assert(golden.stats.perm_attack == gift.attack and golden.stats.perm_health == gift.health)
	return true
