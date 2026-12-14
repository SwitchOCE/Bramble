extends GutTest
## Only the opening retry uses unedited offers. The other cases exercise
## specific markets through the same buy, play and pick actions.

const Trial := preload("res://src/table/trial_recruit.gd")
const Practice := preload("res://src/table/practice_flow.gd")
const ShopCast := preload("res://src/table/grove_shop_cast.gd")
const Barter := preload("res://src/table/barter.gd")
const Carter := preload("res://src/table/leafmould.gd")
const AUNT := &"hayloft-aunt"
const SCOUT := &"hedgerow-scout"
const KNIGHT := &"hedge-knight"
const RAIDER := &"wheat-raider"
const MASTER := &"master-at-arms"
const BUY := {"type": "buy", "spell": true, "index": 0}

var content: GameContent
var flow: Practice
var game: GameSession
var me: PlayerState


func before_all() -> void:
	content = Trial.content_for(Trial.SHIFT, true)


func _fresh() -> Practice:
	var result := Practice.new()
	result.content = content
	result.game_seed = 72
	result.session = content.new_async_session(result.game_seed, {})
	Trial.install(result.session, Trial.SHIFT, true)
	return result


func before_each() -> void:
	flow = _fresh()
	flow.start_round()
	game = flow.session
	me = flow.human()


func _put(id: StringName, slot: int, bought := true, golden := false) -> Unit:
	var unit := game.new_unit(game.library.get_card(id), golden)
	unit.bought_copies = int(bought)
	if slot < 0:
		me.hand.append(unit)
	else:
		me.place(unit, slot)
	return unit


func _buy(id: StringName, slot: int) -> Unit:
	me.shop_units[0] = id
	assert_eq(flow.act({"type": "buy", "index": 0, "slot": slot}), "")
	return me.board[slot]


func _spell() -> Unit:
	me.shop_spells[0] = Barter.ID
	var gold := me.gold
	assert_eq(flow.act(BUY), "")
	assert_eq(me.gold, gold - 1)
	return me.hand[-1]


func _play(spell: Unit, uid: int) -> Dictionary:
	return {"type": "play", "hand": me.hand.find(spell), "slot": -1, "target": uid}


func _refused(action: Dictionary) -> void:
	var before := RecordState.state_hash(game)
	var events := game.events.size()
	var inputs := flow.turns[0].size()
	assert_ne(flow.act(action), "")
	assert_eq(RecordState.state_hash(game), before)
	assert_eq(game.events.size(), events)
	assert_eq(flow.turns[0].size(), inputs)


func _only(id: StringName) -> void:
	var pool: Array[UnitDef] = [game.library.get_card(id)]
	game.unit_odds = ShopOdds.create(pool, game.config.unit_weights_by_tier, [])


func _check_savings(starter: Unit, before: int, after: int) -> void:
	var spell := _spell()
	var rules := game.rules as Trial.ShiftRules
	assert_eq(CoreUtil.to_int(rules.state(me).pending), before)
	var snapshot := RecordState.state_hash(game)
	var loss := rules.saving_lost_without(me, starter)
	assert_eq(RecordState.state_hash(game), snapshot)
	assert_eq(flow.act(_play(spell, starter.uid)), "")
	var remaining := CoreUtil.to_int(rules.state(me).pending)
	assert_eq(remaining, after)
	assert_eq(loss, before - remaining)


func test_another_purchase_can_keep_part_or_all_of_the_discount() -> void:
	me.gold = 6
	var raider := _buy(RAIDER, 0)
	var knight := _buy(KNIGHT, 1)
	assert_eq((game.rules as Trial.ShiftRules).saving_lost_without(me, knight), 0)
	_check_savings(raider, 2, 1)


func test_a_paid_reserve_counts_while_a_starter_remains() -> void:
	_put(SCOUT, 1)
	var knight := _buy(KNIGHT, 0)
	me.shop_units[0] = &"territorial"
	assert_eq(flow.act({"type": "buy", "index": 0}), "")
	_check_savings(knight, 1, 1)


func test_even_an_old_starter_can_be_the_last_one_for_a_paid_reserve() -> void:
	var knight := _put(KNIGHT, 0)
	me.shop_units[0] = &"home-guard"
	assert_eq(flow.act({"type": "buy", "index": 0}), "")
	_check_savings(knight, 2, 0)


func test_trading_a_quartermaster_puts_the_third_reservist_out_of_reach() -> void:
	var master := _put(&"quartermaster", 0)
	_put(SCOUT, 1)
	_put(&"territorial", -1)
	_put(&"territorial", -1)
	me.shop_units[0] = &"home-guard"
	assert_eq(flow.act({"type": "buy", "index": 0}), "")
	assert_eq(game.rules.reserve_limit(me), 3)
	_check_savings(master, 2, 0)
	assert_eq(game.rules.reserve_limit(me), 2)


func test_no_discount_is_at_risk_after_levelling() -> void:
	me.gold = game.rules.upgrade_cost(me) + 3
	var knight := _buy(KNIGHT, 0)
	assert_eq(flow.act({"type": "upgrade"}), "")
	_check_savings(knight, 0, 0)


func test_only_play_offers_barter_and_you_can_save_it_for_later() -> void:
	var prepared := Trial.content_for(Trial.SHIFT)
	assert_true(Trial.compatible(prepared, Trial.SHIFT))
	assert_true(Trial.compatible(content, Trial.SHIFT, true))
	for other: GameContent in [prepared, GameContent.load_default()]:
		assert_false(other.library.has(Barter.ID))
		assert_false(other.registry.has(Barter.CAST))
	assert_gt(game.spell_odds.weight_of(Barter.ID), 0)
	var face := ViewAdapter.card_from_id(content, game, String(Barter.ID))
	assert_eq(CoreUtil.to_int(face.tier), 1)
	assert_eq(CoreUtil.to_int(face.cost), 1)
	assert_eq(str(face.target_kind), "unit")
	assert_true("Discover" in str(face.text))
	assert_true("Compost" in " ".join(CoreUtil.to_array(face.reminders)))
	assert_eq(ShopCast.destination(face), "a starter you bought")
	me.shop_spells[0] = Barter.ID
	me.gold = 0
	_refused(BUY)
	me.gold = 1
	_refused({"type": "buy", "spell": true, "index": 0, "target": 24})
	var spell := _spell()
	assert_eq(me.gold, 0)
	assert_true(
		RecruitActions.targets(ViewAdapter.recruit_state(flow), {"type": "play"}).is_empty()
	)
	_refused(_play(spell, -1))


func test_live_board_uids_match_legal_actions_and_the_shop_preview() -> void:
	var starter := _put(SCOUT, 0)
	var created := _put(SCOUT, 1, false)
	var golden := _put(SCOUT, 2, true, true)
	var top := _put(&"tourney-champion", 3)
	var worked := _put(Carter.ID, 4)
	var high := _put(&"weasel", 5)
	var held := _put(KNIGHT, -1)
	var bury := {"type": "ability", "uid": worked.uid, "mechanic": String(Carter.BURY), "target": 0}
	assert_eq(flow.act(bury), "")
	assert_true(worked.worked_this_turn)
	var before := RecordState.state_hash(game)
	var def := game.library.get_card(Barter.ID)
	var preview := Unit.create(def, -1, false, game.registry, game.config.stat_max)
	var targets := game.recruit.targets_for(me, game.recruit.play_target_of(preview), preview)
	assert_eq(targets, [starter.uid, high.uid] as Array[int])
	assert_eq(RecordState.state_hash(game), before)
	var spell := _spell()
	var want := {"type": "play", "hand": me.hand.find(spell)}
	assert_eq(RecruitActions.targets(ViewAdapter.recruit_state(flow), want), targets)
	for uid: int in [-1, created.uid, golden.uid, top.uid, worked.uid, held.uid, spell.uid, 999]:
		_refused(_play(spell, uid))
	assert_eq(flow.act({"type": "to_hand", "slot": 0}), "")
	var replacement := _put(&"green-recruit", 0)
	_refused(_play(spell, starter.uid))
	assert_same(me.board[0], replacement)
	assert_eq(flow.act({"type": "move", "from": 5, "to": 6}), "")
	assert_eq(flow.act(_play(spell, high.uid)), "")
	assert_null(me.board[6])
	assert_eq(me.discover_options.size(), 3)
	for id: StringName in me.discover_options:
		assert_eq(game.library.get_card(id).tier, 6)


func test_empty_next_tier_cannot_take_a_starter_or_burn_the_spell() -> void:
	var unit := _buy(KNIGHT, 0)
	var spell := _spell()
	_only(MASTER)
	assert_true(Barter.targets(game, me).is_empty())
	_refused(_play(spell, unit.uid))
	_only(RAIDER)
	assert_eq(flow.act(_play(spell, unit.uid)), "")
	assert_eq(me.discover_options, [RAIDER] as Array[StringName])


func test_cost_is_paid_before_the_pick_without_a_sale_death_or_level_discount() -> void:
	var gorger := _put(&"gorger", 1)
	var compost := me.heap(Carter.Compost.HEAP)
	me.gold = 3
	me.slots[0].renown = 5
	var starter := _buy(&"green-recruit", 0)
	var spell := _spell()
	assert_eq(CoreUtil.to_int(Trial.economy(game, me).pending), 1)
	var first := game.events.size()
	var attack := gorger.attack()
	assert_eq(flow.act(_play(spell, starter.uid)), "")
	assert_null(me.find_uid(starter.uid))
	assert_null(me.find_uid(spell.uid))
	assert_eq(me.board_units(), [gorger] as Array[Unit])
	assert_eq(me.slots[0].renown, 5)
	assert_eq(me.gold, 0)
	assert_eq(me.gold_next_turn, 0)
	assert_eq(compost.size(), 0)
	assert_eq(gorger.attack(), attack)
	assert_eq(CoreUtil.to_int(Trial.economy(game, me).pending), 0)
	var kinds: Array[String] = []
	for event: Dictionary in game.events.slice(first):
		kinds.append(str(event.type))
	assert_eq(kinds, ["cast", "trigger", "barter", "discover"] as Array[String])
	var trade := game.events[first + 2]
	assert_eq(CoreUtil.to_int(trade.uid), starter.uid)
	assert_eq(CoreUtil.to_int(trade.source_uid), spell.uid)
	assert_eq(CoreUtil.to_int(trade.slot), 0)
	assert_eq(CoreUtil.to_int(trade.tier), 2)
	_refused({"type": "pick", "index": 3})
	_refused({"type": "end_turn"})
	assert_eq(flow.act({"type": "pick", "index": 0}), "")
	var pick := me.hand[0]
	assert_false(pick.is_bought())
	assert_eq(game.rules.sell_value(me, pick), 1)
	assert_eq(flow.act({"type": "play", "hand": 0, "slot": 0}), "")
	assert_eq(CoreUtil.to_int(Trial.economy(game, me).pending), 0)
	assert_eq(me.gold, 0)


func test_barter_keeps_a_recruit_gift_and_follows_the_unit_tier() -> void:
	var aunt := _buy(AUNT, 0)
	var cousin := me.hand[0]
	assert_eq(cousin.def.id, &"cousin")
	assert_false(aunt.worked_this_turn)
	assert_eq(flow.act(_play(_spell(), aunt.uid)), "")
	assert_eq(me.hand, [cousin] as Array[Unit])
	assert_eq(me.tier, 1)
	assert_eq(me.discover_options.size(), 3)
	for id: StringName in me.discover_options:
		assert_eq(game.library.get_card(id).tier, 3)


func test_second_cast_requires_another_purchase_even_after_fielding_the_pick() -> void:
	me.gold = 6
	var first := _buy(KNIGHT, 0)
	var second := _buy(SCOUT, 1)
	var held := _spell()
	var cast := _spell()
	assert_eq(flow.act(_play(cast, first.uid)), "")
	assert_same(me.hand[0], held)
	_refused(_play(held, second.uid))
	assert_eq(flow.act({"type": "pick", "index": 0}), "")
	assert_eq(flow.act({"type": "play", "hand": 1, "slot": 0}), "")
	_refused(_play(held, me.board[0].uid))
	assert_eq(Barter.targets(game, me), [second.uid] as Array[int])
	assert_eq(flow.act(_play(held, second.uid)), "")
	assert_eq(me.discover_options.size(), 3)
	assert_eq(me.gold, 0)


func test_pick_can_complete_a_triple_but_the_golden_cannot_trade() -> void:
	me.tier = 4
	_put(RAIDER, 1)
	_put(RAIDER, 2)
	var starter := _buy(KNIGHT, 0)
	_only(RAIDER)
	assert_eq(flow.act(_play(_spell(), starter.uid)), "")
	assert_eq(flow.act({"type": "pick", "index": 0}), "")
	assert_eq(me.hand.size(), 2)
	var golden := me.hand[0]
	assert_true(golden.golden)
	assert_eq(golden.bought_copies, 2)
	assert_eq(me.hand[1].def.id, UnitLibrary.TRIPLE_REWARD_ID)
	assert_eq(me.hand[1].counter(&"trial_tier"), 5)
	assert_eq(flow.act({"type": "play", "hand": 0, "slot": 0}), "")
	_only(MASTER)
	var spell := _spell()
	_refused(_play(spell, golden.uid))


func test_an_older_waiting_card_takes_the_spell_space_before_the_pick() -> void:
	_only(MASTER)
	var spell := _spell()
	_put(KNIGHT, -1)
	while me.hand.size() < game.rules.hand_limit(me):
		_put(&"sp_sharpen", -1)
	me.shop_spells[0] = Barter.ID
	_refused(BUY)
	var aunt := _buy(AUNT, 0)
	var cousin := me.waiting_pile[0]
	assert_eq(flow.act(_play(spell, aunt.uid)), "")
	assert_same(me.hand[-1], cousin)
	assert_true(game.recruit.gain_waits(me))
	_refused({"type": "pick", "index": 0, "target": -1})
	assert_eq(flow.act({"type": "pick", "index": 0}), "")
	assert_eq(me.waiting_pile[0].def.id, MASTER)
	assert_true(me.recruit_choices.is_empty())
	assert_eq(flow.act({"type": "play", "hand": 0, "slot": 0}), "")
	assert_true(me.waiting_pile.is_empty())
	assert_eq(me.recruit_choices[0].def.id, MASTER)
	assert_eq(flow.act({"type": "recruit_target", "target": cousin.uid}), "")
	assert_true(cousin.has_mechanic(&"badger_fury"))


func test_last_coin_in_the_opening_shop_replays_from_inputs_alone() -> void:
	for index: int in [0, 1]:
		assert_eq(flow.act({"type": "buy", "index": index, "slot": index}), "")
	assert_eq(me.gold, 1)
	var offer := me.shop_spells.find(Barter.ID)
	assert_ne(offer, -1)
	assert_eq(flow.act({"type": "buy", "spell": true, "index": offer}), "")
	assert_eq(flow.act({"type": "play", "hand": 0, "target": me.board[1].uid}), "")
	assert_eq(flow.act({"type": "pick", "index": 1}), "")
	assert_eq(flow.act({"type": "play", "hand": 0, "slot": 1}), "")
	assert_eq(me.gold, 0)
	flow.finish_round()
	flow.start_round()
	var retry := _fresh()
	assert_eq(retry.repeat_before(flow.turns, 2), "")
	retry.start_round()
	assert_eq(retry.turns, flow.turns)
	assert_eq(retry.session.events, game.events)
	assert_eq(RecordState.state_hash(retry.session), RecordState.state_hash(game))
	assert_eq(CoreUtil.to_int(Trial.economy(game, me).saved), 1)
