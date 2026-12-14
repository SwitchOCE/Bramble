extends GutTest
## The same shelf should lead to recognisably different openings. No extra gold or free cards.

const Field := preload("res://src/table/field.gd")
const Trial := preload("res://src/table/trial_recruit.gd")
const Buyer := preload("res://src/table/buyer.gd")
const Rival := preload("res://src/table/market_buyer.gd")
const Choice := preload("res://src/table/grove_choice.gd")
const Late := preload("res://src/table/late_spells.gd")

var content: GameContent


func before_all() -> void:
	content = Trial.content_for(Trial.SHIFT, true)


func test_the_wider_shop_uses_its_own_buyer() -> void:
	assert_true(Field.new()._ordinary_buyer() is Field.Formation)
	assert_true(Field.new(PackedStringArray(), true)._ordinary_buyer() is Rival)


func _check_actions(acts: Array) -> void:
	for step: Dictionary in acts:
		assert_eq(str(step.result), "", str(step.action))


## At one shelf, saving for next turn is legal, but dropping below a single
## late hit changes the choice. A rich slot belongs under the early attacker.
func test_the_raider_will_wait_for_a_champion_if_health_allows() -> void:
	for health: int in [40, 10]:
		var game := content.new_session(3)
		Trial.install(game, Trial.SHIFT, false)
		game.start_round()
		var me := game.player(0)
		me.health = health
		me.tier = 4
		me.gold = 5
		me.place(game.new_unit(game.library.get_card(&"territorial"), false), 0)
		me.shop_units.assign([&"tourney-champion"])
		me.shop_spells.assign([Rival.Mail.ID, Rival.First.FALLOW])
		var rival := Rival.new()
		rival.take_turn(game, me, Buyer.LEVELS)
		_check_actions(rival.acts)
		var saved := health == 40
		assert_true((me.board[0] == null) == saved)
		assert_true((Rival.First.MARK in me.slots[0].keywords) == saved)
		assert_true(Rival.Mail.pending(game, me).size() == int(saved))
		if not saved:
			continue
		game.finish_round()
		game.start_round()
		assert_true(me.slots[0].renown == Rival.First.RENOWN)
		me.gold = 1
		me.shop_units.clear()
		me.shop_spells.assign([Rival.First.ABOUT_TURN])
		rival.take_turn(game, me, Buyer.LEVELS)
		_check_actions(rival.acts)
		assert_true(
			me.board[0].def.id == &"tourney-champion" and me.board[0].has_mechanic(Rival.First.SWAP)
		)


## The same four cards and three coins should invite different attacks.
func test_a_guard_and_a_donor_want_different_escorts() -> void:
	for policy: String in [Buyer.BOARD, Buyer.PAIRS]:
		var game := content.new_session(103)
		Trial.install(game, Trial.SHIFT, false)
		game.round_number = Choice.TURN - 1
		game.start_round()
		var me := game.player(0)
		me.gold = 3
		me.shop_units.clear()
		me.shop_spells.assign([Rival.First.BURR_COAT, Rival.Hazard.ID])
		var team: Array[StringName] = [
			&"sword-heir", &"fencing-master", &"gate-warden", &"hedgerow-scout"
		]
		for slot: int in team.size():
			me.place(game.new_unit(game.library.get_card(team[slot]), false), slot)
		var rival := Rival.new()
		rival.take_turn(game, me, policy)
		_check_actions(rival.acts)
		var wall := policy == Buyer.BOARD
		var front := 3 if wall else 0
		var back := 6 if wall else 4
		assert_true(me.board[front].def.id == (&"gate-warden" if wall else &"hedgerow-scout"))
		assert_true(me.board[back].def.id == (&"sword-heir" if wall else &"fencing-master"))
		assert_true(me.board[front].has_mechanic(Rival.First.COAT))
		assert_true(me.board[front].has_mechanic(Rival.Hazard.MARK))
		assert_true(me.gold == 0)


func test_the_heir_and_swarm_horn_can_both_use_the_guard() -> void:
	var game := content.new_session(103)
	Trial.install(game, Trial.SHIFT, true)
	game.round_number = Choice.TURN - 1
	game.start_round()
	var me := game.player(0)
	me.gold = 0
	me.shop_units.clear()
	me.shop_spells.clear()
	var team: Array[StringName] = [
		&"wheat-raider",
		&"fencing-master",
		&"needle-page",
		&"gate-warden",
		&"sword-heir",
		&"thimble-captain",
		&"territorial"
	]
	for slot: int in team.size():
		me.place(game.new_unit(game.library.get_card(team[slot]), false), slot)
	var heir := me.board[4]
	var guard := me.board[3]
	assert_true(Choice.Keepsakes.grant(game, me, Choice.Keepsakes.HORN))
	var rival := Rival.new()
	rival.take_turn(game, me, Buyer.BOARD)
	_check_actions(rival.acts)
	var lanes := game.geometry.behind(guard.slot)
	assert_has(lanes, heir.slot)
	assert_false(Choice.horn_slots(game, me).is_empty())


## The same Master can cost four or five. Only Compost with a use for
## the entries pays the extra gold. A Warden can spend them itself.
func test_toll_feeds_sweetbriar_while_taking_an_upgrade() -> void:
	for plan: String in ["feed", "no heap use", "control", "root"]:
		var game := content.new_session(3)
		Trial.install(game, Trial.SHIFT, true)
		game.start_round()
		var me := game.player(0)
		me.tier = 4
		me.gold = 5
		var first := &"sweetbriar" if plan in ["feed", "control"] else &"gate-warden"
		var middle := &"hawthorn-warden" if plan == "root" else &"fencing-master"
		me.place(game.new_unit(game.library.get_card(first), false), 0)
		me.shop_units.assign([&"territorial", middle, &"needle-page"])
		me.shop_spells.assign([Late.NURSE_LOG, Late.HEDGE_TOLL])
		var rival: Buyer = Field.Formation.Compost.new()
		if plan == "control":
			rival = Buyer.new()
		rival.take_turn(game, me, Buyer.LEVELS if plan == "control" else Field.GroveBuyer.LINE)
		_check_actions(rival.acts)
		var cast := plan in ["feed", "root"]
		assert_true(me.turn_ended and me.board[1] != null and me.board[1].def.id == middle)
		assert_eq(me.gold, 0 if cast else 1)
		var heap := me.heap(Field.GroveBuyer.Compost.HEAP)
		assert_eq(heap.size(), 2 if cast else 0)
		if plan == "feed":
			assert_eq(me.board[0].attack(), 5)
			assert_eq(me.board[0].health(), 9)


## The Sentry moves before the Log lands. Its two returns feed the Sergeant.
## With only the Sergeant to help, save all three gold.
func test_procession_backs_a_molting_slot_with_two_neighbours() -> void:
	for supported: bool in [true, false]:
		var game := content.new_session(44)
		Trial.install(game, Trial.SHIFT, true)
		game.start_round()
		var me := game.player(0)
		me.tier = 4
		me.gold = 3
		me.shop_units.clear()
		me.shop_spells.assign([Late.NURSE_LOG])
		var team: Array[StringName] = [&"colour-sergeant", &"husk-sentry"]
		if supported:
			team.append_array([&"skin-shedder", &"wheat-raider"])
		for slot: int in team.size():
			me.place(game.new_unit(game.library.get_card(team[slot]), false), slot)
		var trainer := me.board[0]
		var rival := Field.Procession.new()
		rival.take_turn(game, me, Field.Procession.POLICY)
		_check_actions(rival.acts)
		assert_true(me.turn_ended and me.board[0].def.id == &"husk-sentry")
		assert_eq(me.slots[0].keywords.has(Late.LOG_MARK), supported)
		assert_eq(me.gold, 0 if supported else 3)
		if supported:
			var enemy := game.player(game.opponent_of(0))
			for slot: int in 4:
				enemy.place(game.new_unit(game.library.get_card(&"fencing-master"), true), slot)
			game.finish_round()
			assert_gte(trainer.stats.own_health(), trainer.def.health + 2 * Late.HEALTH)


func test_compost_buys_what_it_can_field_and_buries_what_it_cannot_afford() -> void:
	var game := content.new_session(23)
	Trial.install(game, Trial.SHIFT, true)
	game.start_round()
	var me := game.player(0)
	me.tier = 4
	me.gold = 3
	me.place(game.new_unit(game.library.get_card(Trial.Market.Leafmould.ID), false), 4)
	me.shop_units.assign([&"wheat-raider", &"husk-sentry", &"hawthorn-warden"])
	me.shop_spells.clear()
	var heap := me.heap(Field.GroveBuyer.Compost.HEAP)
	heap.add(&"needle-page", 1)
	heap.add(&"hedge-knight", 1)
	var rival := Field.Formation.Compost.new()
	rival.take_turn(game, me, Field.GroveBuyer.LINE)
	_check_actions(rival.acts)
	assert_eq(me.gold, 0)
	assert_eq(me.board[0].def.id, &"wheat-raider")
	assert_eq(me.shop_units.count(PlayerState.NO_CARD), 3)
	assert_eq(heap.size(), 3)
	assert_eq(str(heap.highest_except([]).id), "hawthorn-warden")
