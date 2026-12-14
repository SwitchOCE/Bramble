extends GutTest

const Trial := preload("res://src/table/trial_recruit.gd")
const Rival := preload("res://src/table/market_buyer.gd")
const PAGE := &"needle-page"
const SCOUT := &"hedgerow-scout"
const RAIDER := &"wheat-raider"

var content: GameContent
var game: GameSession
var me: PlayerState


func before_all() -> void:
	content = Trial.content_for(Trial.SHIFT, true)


func before_each() -> void:
	game = content.new_session(72)
	Trial.install(game, Trial.SHIFT, true)
	game.start_round()
	me = game.player(0)
	me.shop_units.assign([SCOUT, PAGE])
	me.shop_spells.assign([Trial.Market.Barter.ID])


func _shop(policy := Rival.LEVELS) -> Rival:
	var rival := Rival.new()
	rival.take_turn(game, me, policy)
	for step: Dictionary in rival.acts:
		assert_eq(str(step.result), "", str(step.action))
	assert_true(me.turn_ended)
	return rival


func test_raider_trades_the_page_and_keeps_the_scout_discount() -> void:
	var rival := _shop()
	assert_eq(me.gold, 0)
	assert_eq(CoreUtil.to_array(rival.stats["rewards"]), [2])
	assert_gte(me.board_count(), 2)  # A Hayloft Aunt can bring a Cousin.
	assert_eq(rival._copies(SCOUT), 1)
	assert_eq(rival._copies(PAGE), 0)
	game.finish_round()
	game.start_round()
	assert_eq(CoreUtil.to_int(Trial.economy(game, me).saved), 1)


func test_board_keeps_the_same_opening() -> void:
	var rival := _shop(Rival.BOARD)
	assert_eq(rival._copies(PAGE), 1)
	assert_eq(me.gold, 1)


func test_raider_keeps_a_pair() -> void:
	me.shop_units.assign([PAGE, PAGE])
	var rival := _shop()
	assert_eq(rival._copies(PAGE), 2)
	assert_eq(me.gold, 1)


func test_raider_keeps_two_strong_starters() -> void:
	me.shop_units.assign([SCOUT, &"hedge-knight"])
	var rival := _shop()
	assert_eq(rival._copies(&"hedge-knight"), 1)
	assert_eq(me.gold, 1)


func test_raider_keeps_the_only_purchase() -> void:
	me.shop_units.assign([PAGE])
	var rival := _shop()
	assert_eq(rival._copies(PAGE), 1)
	assert_eq(me.gold, 3)


func test_trade_settles_a_triple_and_its_reward_before_formation() -> void:
	var pool: Array[UnitDef] = [game.library.get_card(RAIDER)]
	game.unit_odds = ShopOdds.create(pool, game.config.unit_weights_by_tier, [])
	for slot: int in 2:
		me.place(game.new_unit(pool[0], false), slot)
	var rival := _shop()
	assert_eq(CoreUtil.to_array(rival.stats["rewards"]), [2, 2])
	assert_true(me.hand.is_empty())
	assert_true(me.discover_options.is_empty())
	assert_eq(me.board_count(), 3)
	assert_eq(rival._copies(RAIDER), 1)
