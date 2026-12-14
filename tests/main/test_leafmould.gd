extends GutTest
## Controlled offers in the Play market. Use normal targeting, fights and hand admission.

const Trial := preload("res://src/table/trial_recruit.gd")
const Practice := preload("res://src/table/practice_flow.gd")
const Clarity := preload("res://src/table/shift_clarity.gd")
const Leafmould := preload("res://src/table/leafmould.gd")
const CARTER := Leafmould.ID
const HEAP := Leafmould.Compost.HEAP
const SCOUT := &"hedgerow-scout"
const BUGLER := &"bugler"
const ROOT := &"blackthorn-sapling"
const QUEEN := &"hornet-queen"
const CHAMPION := &"tourney-champion"

var content: GameContent
var flow: Practice
var game: GameSession
var me: PlayerState


func before_all() -> void:
	content = Trial.content_for(Trial.SHIFT, true)


func _fresh() -> Practice:
	var play := Practice.new()
	play.content = content
	play.game_seed = 87023
	play.session = content.new_session(play.game_seed)
	Trial.install(play.session, Trial.SHIFT, true)
	play.human().tier = 6
	return play


func before_each() -> void:
	flow = _fresh()
	game = flow.session
	me = flow.human()


func _put(id: StringName, slot: int, golden := false) -> Unit:
	var unit := game.new_unit(content.library.get_card(id), golden)
	if slot < 0:
		me.hand.append(unit)
	else:
		me.place(unit, slot)
	return unit


func _add(id: StringName, count := 1) -> void:
	for _i: int in count:
		me.heap(HEAP).add(id, content.library.get_card(id).tier)


func _next(wall := false) -> void:
	if wall:
		var foe := game.player(game.opponent_of(0))
		var giant := game.new_unit(content.library.get_card(SCOUT), false)
		giant.stats.set_attack = 100
		giant.stats.set_health = 1000
		foe.place(giant, 0)
	game.recruit.refresh_auras(me)
	flow.finish_round()
	flow.start_round()


func _preview() -> Dictionary:
	game.recruit.refresh_auras(me)
	var state := ViewAdapter.recruit_state(flow)
	var before := RecordState.state_hash(game)
	var events := game.events.size()
	Clarity.prepare(state, flow)
	assert_eq(RecordState.state_hash(game), before)
	assert_eq(game.events.size(), events)
	return state


func _hint(state: Dictionary, slot: int) -> String:
	var card: Dictionary = state.board[slot]
	return str(card.sources[-1])


func _after(state: Dictionary, index: int) -> String:
	var offer: Dictionary = state.shop_units[index]
	return str(offer.get("after_bury", ""))


func _bury(unit: Unit, target: int) -> Dictionary:
	return {
		"type": "ability", "mechanic": String(Leafmould.BURY), "uid": unit.uid, "target": target
	}


func test_only_play_replaces_the_briar_buff_and_golden_keeps_the_price() -> void:
	var study := Trial.content_for(Trial.SHIFT)
	assert_true(Trial.compatible(study, Trial.SHIFT))
	assert_true(Trial.compatible(content, Trial.SHIFT, true))
	assert_false(Trial.compatible(study, Trial.SHIFT, true))
	assert_false(Trial.compatible(content, Trial.SHIFT))
	assert_false(study.registry.has(Leafmould.TAKE) or study.registry.has(Leafmould.BURY))
	assert_true("thorn_bury_feed" in study.mechanics_of(String(CARTER)))
	assert_false("thorn_bury_feed" in content.mechanics_of(String(CARTER)))
	assert_true(content.registry.errors.is_empty() and content.library.errors.is_empty())
	var plain := ViewAdapter.printed_unit(content, CARTER, false)
	var golden := ViewAdapter.printed_unit(content, CARTER, true)
	assert_eq(CoreUtil.to_int(plain.tier), 4)
	assert_eq(CoreUtil.to_int(plain.attack), 5)
	assert_eq(CoreUtil.to_int(plain.health), 11)
	assert_true("Bury.\n" in str(plain.text) and "3 Compost" in str(plain.text))
	assert_true("3 Compost" in str(golden.text) and "2 highest-tier units" in str(golden.text))
	assert_true("Newest wins ties" in " ".join(CoreUtil.to_array(plain.reminders)))


func test_free_bury_accepts_only_occupied_offers_once_per_turn() -> void:
	flow.start_round()
	me.shop_units.assign([CARTER, QUEEN, PlayerState.NO_CARD, BUGLER])
	assert_eq(flow.act({"type": "buy", "index": 0, "slot": 4}), "")
	var cart := me.board[4]
	assert_eq(me.gold, 0)
	var empty := _preview()
	assert_true("No Compost" in _hint(empty, 4) and not me.heaps.has(HEAP))
	var card: Dictionary = empty.board[4]
	var button: Dictionary = card.abilities[0]
	assert_true(CoreUtil.to_bool(button.usable))
	assert_eq(CoreUtil.to_int(button.cost), 0)
	assert_eq(str(button.target_kind), "shop")
	assert_true("No Compost" in str(button.reminder))
	var want := {"type": "ability", "uid": cart.uid}
	assert_true(RecruitActions.targets(empty, want) == [1, 3])
	assert_has(game.legal_actions(0), _bury(cart, 1))
	var before := me.view()
	for miss: int in [-1, 0, 2, 4]:
		assert_ne(flow.act(_bury(cart, miss)), "")
	assert_true(me.view() == before and flow.turns[0].size() == 1)
	_add(SCOUT)
	_add(BUGLER)
	var state := _preview()
	assert_true("Need 1 more" in _hint(state, 4))
	assert_true("Hornet Queen" in _after(state, 1))
	assert_eq(flow.act(_bury(cart, 1)), "")
	assert_eq(me.shop_units[1], PlayerState.NO_CARD)
	assert_true(me.gold == 0 and me.heap(HEAP).size() == 3)
	assert_true(cart.attack() == 5 and cart.health() == 11 and cart.worked_this_turn)
	assert_ne(flow.act(_bury(cart, 3)), "")
	assert_eq(flow.act({"type": "to_hand", "slot": 4}), Recruit.WORKED_ERROR)
	state = _preview()
	assert_true("Hornet Queen" in _hint(state, 4))
	assert_eq(_after(state, 3), "")
	assert_true(RecruitActions.targets(state, want).is_empty())
	_next()
	assert_true(me.heap(HEAP).size() == 0 and me.hand.size() == 1)
	assert_true(me.hand[0].def.id == QUEEN and not me.hand[0].golden and not me.hand[0].is_bought())
	assert_has(game.legal_actions(0), _bury(cart, 0))
	assert_eq(flow.act({"type": "sell", "hand": 0}), "")
	assert_eq(me.heap(HEAP).size(), 0)
	assert_eq(flow.act({"type": "to_hand", "slot": 4}), "")
	assert_ne(flow.act(_bury(cart, 0)), "")
	_add(SCOUT, 3)
	_next()
	assert_true(me.hand == [cart] and me.heap(HEAP).size() == 3)


func test_payment_needs_a_fight_and_all_three_entries() -> void:
	_put(CARTER, 4)
	_add(SCOUT, 3)
	flow.start_round()
	assert_true(me.hand.is_empty() and me.heap(HEAP).size() == 3)
	me.heap(HEAP).spend_lowest(1)
	_next()
	assert_true(me.hand.is_empty() and me.heap(HEAP).size() == 2)


func test_newest_tie_wins_and_oldest_pays_in_board_order() -> void:
	flow.start_round()
	var second := _put(CARTER, 5, true)
	_put(CARTER, 4)
	for id: StringName in [SCOUT, &"needle-page", &"hedge-knight", &"territorial", BUGLER, QUEEN]:
		_add(id)
	me.shop_units[0] = CHAMPION
	var state := _preview()
	assert_true("Hornet Queen" in _hint(state, 4))
	assert_true("Tourney Champion" in _after(state, 0))
	assert_true("Hornet Queen and Bugler" in _after(state, 0))
	assert_eq(flow.act(_bury(second, 0)), "")
	state = _preview()
	assert_true("Tourney Champion" in _hint(state, 4))
	assert_true("Hornet Queen and Bugler" in _hint(state, 5))
	_next()
	assert_eq(me.hand.size(), 3)
	assert_true(me.hand[0].def.id == CHAMPION and me.hand[1].def.id == QUEEN)
	assert_eq(me.hand[2].def.id, BUGLER)
	assert_true(me.heap(HEAP).view() == [{"id": "territorial", "tier": 1}])


func test_root_can_spend_first_and_an_extra_bury_can_cover_it() -> void:
	flow.start_round()
	_put(CARTER, 4)
	_put(ROOT, 0)
	_add(SCOUT, 2)
	_add(QUEEN)
	var state := _preview()
	assert_true("Root could stop" in _hint(state, 4))
	assert_true("Root could stop" not in _after(state, 0))
	_next(true)
	assert_true(me.hand.is_empty() and me.heap(HEAP).size() == 2)
	assert_eq(str(me.heap(HEAP).highest_except([]).id), String(QUEEN))


func test_only_the_cheapest_root_and_eligible_reserves_threaten_payment() -> void:
	flow.start_round()
	_put(CARTER, 5)
	_put(&"hawthorn-warden", 0)
	_put(&"the-old-hedge", 4)
	_add(SCOUT, 4)
	assert_true("Root could stop" not in _hint(_preview(), 5))
	assert_eq(flow.act({"type": "move", "from": 4, "to": 6}), "")
	assert_true("Root could stop" in _hint(_preview(), 5))
	_add(SCOUT)
	var root := _put(ROOT, -1)
	assert_true(root.grant(game.registry, Trial.ShiftSpells.LOAN))
	assert_true("Root could stop" in _hint(_preview(), 5))
	for _i: int in game.rules.reserve_limit(me):
		_put(&"territorial", -1)
	assert_eq(flow.act({"type": "swap_hand", "uid": root.uid, "target": me.hand[-1].uid}), "")
	assert_true("Root could stop" not in _hint(_preview(), 5))


func test_seed_can_fund_the_delivery_during_the_fight() -> void:
	flow.start_round()
	_put(CARTER, 4)
	_put(&"wheat-raider", 0)
	_add(QUEEN)
	assert_true("Need 2 more" in _hint(_preview(), 4))
	_next(true)
	assert_true(me.heap(HEAP).size() == 0 and me.hand[0].def.id == QUEEN)


func test_golden_waits_for_hand_space_in_pick_order() -> void:
	flow.start_round()
	_put(CARTER, 4, true)
	_add(SCOUT)
	_add(QUEEN)
	_add(CHAMPION)
	for _i: int in game.rules.hand_limit(me) - 1:
		_put(&"fallow", -1)
	assert_true("1 space in hand now" in _hint(_preview(), 4))
	_put(&"fallow", -1)
	assert_true("Full hand" in _hint(_preview(), 4))
	_next()
	assert_true(me.heap(HEAP).size() == 0 and me.waiting_pile.size() == 2)
	for slot: int in [0, 1]:
		assert_eq(flow.act({"type": "play", "hand": 0, "target": slot}), "")
		assert_eq(me.hand[-1].def.id, CHAMPION if slot == 0 else QUEEN)
	assert_true(me.waiting_pile.is_empty())


func test_created_copy_completes_a_triple_but_only_bought_copies_return() -> void:
	flow.start_round()
	_put(CARTER, 4)
	for slot: int in [0, 1]:
		_put(BUGLER, slot).bought_copies = 1
	_add(SCOUT, 2)
	_add(BUGLER)
	_next()
	assert_true(me.hand.size() == 2 and me.hand[0].golden and me.hand[0].bought_copies == 2)
	assert_eq(me.hand[1].def.id, UnitLibrary.TRIPLE_REWARD_ID)
	assert_eq(flow.act({"type": "sell", "hand": 0}), "")
	assert_eq(me.heap(HEAP).size(), 2)


func test_delivered_recruit_needs_a_target_before_another_bury() -> void:
	flow.start_round()
	var cart := _put(CARTER, 4)
	_add(SCOUT, 2)
	_add(&"master-at-arms")
	_next()
	assert_eq(me.recruit_choices.size(), 1)
	assert_eq(_after(_preview(), 0), "")
	assert_ne(flow.act(_bury(cart, 0)), "")
	assert_eq(flow.act({"type": "recruit_target", "target": cart.uid}), "")
	assert_true(cart.has_mechanic(&"badger_fury"))
	assert_has(game.legal_actions(0), _bury(cart, 0))


func _opening(play: Practice) -> void:
	var player := play.human()
	player.shop_units.assign([QUEEN, CARTER])
	for id: StringName in [CARTER, CHAMPION]:
		var unit := play.session.new_unit(content.library.get_card(id), false)
		unit.bought_copies = 1
		player.hand.append(unit)
	for _i: int in 2:
		player.heap(HEAP).add(SCOUT, content.library.get_card(SCOUT).tier)


func test_a_later_sale_changes_the_pick_and_survives_a_retry() -> void:
	_opening(flow)
	flow.start_round()
	var state := _preview()
	var offer: Dictionary = state.shop_units[1]
	var held: Dictionary = state.hand[0]
	assert_true("Hedgerow Scout" in str(offer.sources[-1]))
	assert_eq(str(held.sources[-1]), str(offer.sources[-1]))
	assert_eq(_after(state, 0), "")
	assert_eq(flow.act({"type": "play", "hand": 0, "slot": 4}), "")
	assert_eq(flow.act(_bury(me.board[4], 0)), "")
	assert_true("Hornet Queen" in _hint(_preview(), 4))
	assert_eq(flow.act({"type": "sell", "hand": 0}), "")
	assert_true("Tourney Champion" in _hint(_preview(), 4))
	_next()
	assert_true(me.hand.size() == 1 and me.hand[0].def.id == CHAMPION)
	assert_eq(str(me.heap(HEAP).highest_except([]).id), String(QUEEN))
	var retry := _fresh()
	_opening(retry)
	assert_eq(retry.repeat_before(flow.turns, 2), "")
	retry.start_round()
	assert_eq(retry.human().view(), me.view())


func test_reserve_can_take_root_when_it_arrives_in_front_of_a_hedge() -> void:
	flow.start_round()
	_put(CARTER, 5)
	_put(&"hedge-knight", 0)
	_put(&"the-old-hedge", 4)
	_add(SCOUT, 4)
	assert_true("Root could stop" not in _hint(_preview(), 5))
	_put(&"territorial", -1)
	assert_true("Root could stop" in _hint(_preview(), 5))


func test_a_triple_opens_space_for_the_second_gift() -> void:
	flow.start_round()
	_put(CARTER, 4, true)
	for _i: int in 4:
		_put(&"fallow", -1)
	_put(BUGLER, -1)
	_put(BUGLER, -1)
	for id: StringName in [SCOUT, &"needle-page", BUGLER]:
		_add(id)
	assert_true("1 space in hand now" in _hint(_preview(), 4))
	_next()
	assert_true(me.waiting_pile.is_empty())
	assert_eq(me.hand.size(), 7)
	assert_true(me.hand.any(func(u: Unit) -> bool: return u.def.id == BUGLER and u.golden))
	assert_true(me.hand.any(func(u: Unit) -> bool: return u.def.id == &"needle-page"))


func test_an_extra_cousin_can_fill_the_second_space() -> void:
	flow.start_round()
	_put(CARTER, 4, true)
	for _i: int in 5:
		_put(&"fallow", -1)
	for id: StringName in [SCOUT, &"needle-page", &"hayloft-aunt"]:
		_add(id)
	assert_true("2 spaces in hand now" in _hint(_preview(), 4))
	_next()
	assert_eq(me.hand.size(), 7)
	assert_eq(me.waiting_pile.size(), 1)
	assert_eq(me.waiting_pile[0].def.id, &"needle-page")
	assert_eq(
		preload("res://src/table/delivery.gd").delivered(flow).cart,
		PackedStringArray(["Hayloft Aunt", "Needle Page (waiting)"])
	)
