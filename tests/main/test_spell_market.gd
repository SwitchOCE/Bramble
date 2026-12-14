extends GutTest
## The cards and prices a new Play table shares with its seven opponents.

const Choice := preload("res://src/table/grove_choice.gd")
const Links := preload("res://src/table/grove_links_rules.gd")
const KeepsakeUI := preload("res://src/table/grove_keepsake_ui.gd")
const Inheritance := preload("res://src/table/inheritance.gd")
const Trial := preload("res://src/table/trial_recruit.gd")
const Market := preload("res://src/table/market.gd")
const Practice := preload("res://src/table/practice_flow.gd")
const Delivery := preload("res://src/table/delivery.gd")
const Mail := preload("res://src/table/night_mail.gd")
const Pay := preload("res://src/table/hazard_pay.gd")
const Spells := preload("res://src/table/first_spells.gd")

var cards: GameContent
var flow: Practice
var me: PlayerState


func before_all() -> void:
	cards = Trial.content_for(Trial.SHIFT, true)


func _fresh(game_seed: int) -> Practice:
	var result := Practice.new()
	result.content = cards
	result.game_seed = game_seed
	result.session = cards.new_async_session(game_seed, {})
	Trial.install(result.session, Trial.SHIFT, true)
	return result


func before_each() -> void:
	flow = _fresh(14)
	flow.start_round()
	me = flow.human()


func _cast(id: StringName, target: int) -> void:
	me.shop_spells[0] = id
	assert_eq(flow.act({"type": "buy", "spell": true, "index": 0}), "")
	assert_eq(flow.act({"type": "play", "hand": me.hand.size() - 1, "target": target}), "")


func test_discovery_and_prepared_shops_keep_their_own_odds_and_prices() -> void:
	var prepared := Trial.content_for(Trial.SHIFT)
	assert_false(Trial.compatible(prepared, Trial.SHIFT, true))
	assert_false(Trial.compatible(cards, Trial.SHIFT))
	assert_ne(Trial.identity(Trial.SHIFT, true, false), Trial.identity(Trial.SHIFT, true, true))
	assert_eq(prepared.library.get_card(&"sp_forage").cost, 5)
	assert_eq(cards.library.get_card(&"sp_forage").cost, 6)
	var game := flow.session
	assert_eq(game.rules.income(me, 4), 11)
	assert_eq(game.rules.income(me, 5), 12)
	var shelf := (game.recruit as Trial)._shelf
	for unit: UnitDef in cards.library.drawable_cards(false):
		if unit.tier == 6:
			assert_eq(shelf.weight_of(unit.id), 15)
			assert_eq(game.unit_odds.weight_of(unit.id), 7)


func test_only_base_income_is_limited_and_only_in_play() -> void:
	var game := flow.session
	var incomes: Array[int] = [5, 7, 9, 11, 12, 13, 13, 13]
	for i: int in incomes.size():
		assert_eq(game.rules.income(me, i + 1), incomes[i])
	game.round_number = 15
	assert_eq(CoreUtil.to_int(ViewAdapter.recruit_state(flow).next_turn_income), 13)
	me.gold = 4
	me.gold_next_turn = Pay.PAYOUT
	flow.start_round()
	assert_eq(me.gold, 4 + 13 + Pay.PAYOUT)
	assert_eq(me.gold_next_turn, 0)

	var prepared := Trial.content_for(Trial.SHIFT).new_session(14)
	var base := prepared.rules.income(prepared.player(0), 16)
	Trial.install(prepared, Trial.SHIFT, true)
	assert_gt(base, 13)
	assert_eq(prepared.rules.income(prepared.player(0), 16), base)


func test_one_frozen_spell_leaves_room_for_a_different_offer_on_either_side() -> void:
	var game := flow.session
	for slot: int in 2:
		for frozen: StringName in [Spells.ABOUT_TURN, Spells.BURR_COAT, Pay.ID, &"sp_sharpen"]:
			var shelf: Array[StringName] = [PlayerState.NO_CARD, PlayerState.NO_CARD]
			shelf[slot] = frozen
			Market.fill_spells(shelf, 2, game.spell_odds, 1, game.recruit.shop_rng(me))
			assert_eq(shelf[slot], frozen)
			assert_ne(shelf[1 - slot], frozen)
			assert_ne(shelf[1 - slot], PlayerState.NO_CARD)


func test_a_fatal_first_fight_pays_for_a_level_a_refresh_and_a_tier_two() -> void:
	me.shop_units[0] = &"needle-page"
	assert_eq(flow.act({"type": "buy", "index": 0, "slot": 0}), "")
	var fighter := me.board[0]
	_cast(Pay.ID, fighter.uid)
	assert_eq(me.gold, 1)
	var game := flow.session
	var wall := game.new_unit(cards.library.get_card(&"harvest-piper"), false)
	wall.stats.set_attack = 100
	wall.stats.set_health = 1000
	game.player(game.opponent_of(0)).place(wall, 0)
	flow.finish_round()
	assert_eq(me.gold_next_turn, Pay.PAYOUT)
	flow.start_round()
	assert_false(fighter.has_mechanic(Pay.MARK))
	assert_eq(me.gold, 11)
	assert_eq(flow.act({"type": "upgrade"}), "")
	assert_eq(flow.act({"type": "refresh"}), "")
	assert_eq(me.gold, 3)


func test_about_turn_changes_three_inheritances_only_while_the_giver_starts() -> void:
	var game := flow.session
	var scout := game.new_unit(cards.library.get_card(&"hedgerow-scout"), false)
	var heir := game.new_unit(cards.library.get_card(&"sword-heir"), false)
	me.place(scout, 0)
	me.place(heir, 4)
	me.place(game.new_unit(cards.library.get_card(&"harvest-piper"), false), 2)
	_cast(Spells.ABOUT_TURN, scout.uid)
	var offer := Links._sword(game.geometry, me, heir)
	assert_eq(CoreUtil.to_array(offer.shares), ["+10/+3"])
	assert_eq(CoreUtil.to_int(Inheritance.preview(flow, 0, 0).attack), 10)
	assert_eq(KeepsakeUI._own(scout), 10)
	assert_eq(flow.act({"type": "to_hand", "slot": 0}), "")
	assert_eq(KeepsakeUI._own(scout), 3)


func test_swarm_horn_forecast_counts_the_burr_coat_guard_only_for_one_fight() -> void:
	var game := flow.session
	var scout := game.new_unit(cards.library.get_card(&"hedgerow-scout"), false)
	me.place(scout, 0)
	assert_true(Choice.horn_slots(game, me).is_empty())
	_cast(Spells.BURR_COAT, scout.uid)
	assert_eq(Choice.horn_slots(game, me), game.geometry.behind(0))
	flow.finish_round()
	flow.start_round()
	assert_true(Choice.horn_slots(game, me).is_empty())


func test_fallow_checks_the_last_formation_and_pays_only_once() -> void:
	me.gold = 8
	me.tier = 2
	_cast(Spells.FALLOW, 0)
	_cast(Spells.FALLOW, 1)
	assert_eq(flow.act({"type": "buy", "index": 0, "slot": 0}), "")
	assert_eq(flow.act({"type": "move", "from": 0, "to": 1}), "")
	for turn: int in [2, 3]:
		flow.finish_round()
		flow.start_round()
		assert_eq(flow.session.round_number, turn)
		assert_eq(me.slots[0].renown, Spells.RENOWN)
		assert_eq(me.slots[1].renown, 0)
		assert_false(me.slots[0].keywords.has(Spells.MARK))
		assert_false(me.slots[1].keywords.has(Spells.MARK))


func test_night_mail_leaves_the_shop_now_and_arrives_on_retry() -> void:
	# Play through a real upgrade and refresh. Every action has to survive a retry.
	flow.keepsakes_enabled = true
	flow.finish_round()
	flow.start_round()
	assert_eq(flow.act({"type": "upgrade"}), "")
	flow.finish_round()
	flow.start_round()
	assert_eq(flow.act({"type": "upgrade"}), "")
	flow.finish_round()
	flow.start_round()
	for _roll: int in 8:
		if me.shop_spells.has(Mail.ID) or me.gold < 3 + flow.session.rules.refresh_cost(me):
			break
		assert_eq(flow.act({"type": "refresh"}), "")
	var index := me.shop_spells.find(Mail.ID)
	assert_ne(index, -1)
	var unit := me.shop_units[0]
	var before := me.gold
	assert_eq(flow.act({"type": "buy", "spell": true, "index": index}), "")
	assert_eq(flow.act({"type": "play", "hand": 0, "target": 0}), "")
	assert_eq(me.gold, before - 3)
	assert_eq(me.shop_units[0], PlayerState.NO_CARD)
	assert_true(me.hand.is_empty())
	assert_eq(StringName(str(Mail.pending(flow.session, me)[0].id)), unit)
	assert_eq(flow.act({"type": "freeze"}), "")
	flow.finish_round()
	flow.start_round()
	assert_true(Mail.pending(flow.session, me).is_empty())
	assert_eq(me.hand[0].def.id, unit)
	var receipt := PackedStringArray([me.hand[0].def.name])
	assert_eq(Delivery.delivered(flow).mail, receipt)
	assert_eq(flow.act({"type": "keepsake", "id": flow.keepsake_offers()[0]}), "")
	assert_eq(Delivery.delivered(flow).mail, receipt)
	var retry := _fresh(flow.game_seed)
	retry.keepsakes_enabled = true
	assert_eq(retry.repeat_before(flow.turns, 5), "")
	retry.start_round()
	assert_eq(Delivery.delivered(retry).mail, receipt)
	assert_eq(retry.act(CoreUtil.to_dict(flow.turns[-1][0])), "")
	assert_eq(retry.human().view(), me.view())
	assert_eq(flow.act({"type": "refresh"}), "")
	assert_true(Delivery.delivered(flow).mail.is_empty())


func test_deliveries_separate_the_cart_from_the_mail_and_the_cost() -> void:
	var cart := flow.session.new_unit(cards.library.get_card(Market.Leafmould.ID), true)
	me.place(cart, 4)
	me.shop_units[2] = &"needle-page"
	_cast(Mail.ID, 2)
	var heap := me.heap(Market.Leafmould.Compost.HEAP)
	heap.add(&"hedge-knight", 1)
	heap.add(&"husk-sentry", cards.library.get_card(&"husk-sentry").tier)
	heap.add(&"fencing-master", cards.library.get_card(&"fencing-master").tier)
	flow.finish_round()
	flow.start_round()
	var receipt := Delivery.delivered(flow)
	assert_eq(receipt.mail, PackedStringArray(["Needle Page"]))
	assert_eq(receipt.cart, PackedStringArray(["Fencing Master", "Husk Sentry"]))
	assert_eq(heap.size(), 0)
	assert_eq(flow.act({"type": "refresh"}), "")
	assert_true(Delivery.delivered(flow).cart.is_empty())
