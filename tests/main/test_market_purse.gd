extends GutTest
## Read both gold numbers through the ordinary Play controller and recruit pointer.

const Trial := preload("res://src/table/trial_recruit.gd")
const Practice := preload("res://src/table/practice_flow.gd")
const Controller := preload("res://src/table/trial_controller.gd")
const Purse := preload("res://src/table/market_purse.gd")

var _cards: GameContent
var _flow: Practice
var _game: Controller
var _screen: RecruitScreen
var _tip: Purse
var _muted: bool


func before_all() -> void:
	_cards = Trial.content_for(Trial.SHIFT, true)


func before_each() -> void:
	_muted = GameSettings.muted()
	GameSettings.set_muted(true, false)
	_flow = Practice.new()
	_flow.content = _cards
	_flow.game_seed = 14
	_flow.session = _cards.new_session(_flow.game_seed)
	Trial.install(_flow.session, Trial.SHIFT, true)
	_flow.human().shop_units.append(&"hedge-knight")
	_game = Controller.new()
	add_child_autofree(_game)
	_game.start(_flow)
	_screen = _game.recruit
	_screen.settle()
	_tip = _screen._stage.get_node("GoldForecast") as Purse


func after_each() -> void:
	GameSettings.set_muted(_muted, false)
	await wait_process_frames(2)


func _hover(key: String) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = _screen._frame.position + L1Layout.rect(key).get_center()
	_screen._gui_input(motion)
	_tip._process(0.0)


func _lines() -> Array[String]:
	var lines: Array[String] = []
	for label: GlassText in _tip.get_children():
		lines.append(label.words)
	return lines


func test_level_hint_explains_how_a_purchase_in_hand_can_qualify() -> void:
	_hover("shop.tier")
	await wait_process_frames(2)
	var level := _screen._stage.get_node("LevelSaving/SavingsTip") as Control
	assert_true(level.visible)
	var words: Array[String] = []
	for child: Control in level.get_children():
		if child is GlassText:
			words.append((child as GlassText).words)
	assert_has(words, "Field a new purchase. In hand, it needs Reserve.")
	assert_has(words, "Look for that keyword or cast Second Shift.")


func test_fielding_one_starter_changes_tomorrows_budget_without_advancing_the_shop() -> void:
	assert_false(_tip.visible)
	_hover("right.gold")
	assert_true(_tip.visible)
	assert_has(_lines(), "5 kept + 7 income = 12 gold")
	assert_has(_lines(), "Level to tier 2  ·  8 gold")
	assert_has(_lines(), "0 left")
	_game.request({"type": "buy", "index": 0, "slot": 0})
	assert_true(_screen._motion.active())
	_hover("right.income")
	assert_false(_tip.visible)
	_screen.settle()
	var before := RecordState.state_hash(_flow.session)
	var events := _flow.session.events.size()
	_hover("right.income")
	assert_true(_tip.visible)
	var lines := _lines()
	assert_has(lines, "3 kept + 7 income = 10 gold")
	assert_has(lines, "Level to tier 2  ·  7 gold")
	assert_has(lines, "3 left")
	assert_has(lines, "Then refresh and buy  ·  4 gold")
	assert_has(lines, "1 short")
	assert_has(lines, "1 to refresh, 3 for a tier 2 unit if one appears.")
	assert_false(_tip.get_rect().intersects(L1Layout.rect("shop.tablet")))
	_hover("shop.tier")
	await wait_process_frames(2)
	var level := _screen._stage.get_node("LevelSaving/SavingsTip") as Control
	assert_true(level.visible)
	assert_false(_tip.visible)
	_hover("right.gold")
	await wait_process_frames(2)
	assert_false(level.visible)
	assert_true(_tip.visible)
	assert_eq(_lines(), lines)
	assert_eq(RecordState.state_hash(_flow.session), before)
	assert_eq(_flow.session.events.size(), events)
	assert_eq(_flow.turns[0].size(), 1)
	_flow.finish_round()
	_game._next_round()
	assert_eq(_flow.human().gold, 10)
	assert_eq(_flow.session.rules.upgrade_cost(_flow.human()), 7)


func test_quote_uses_the_first_refresh_and_counts_both_shortfalls() -> void:
	var me := _flow.human()
	me.tier = 3
	me.refreshes_paid = _flow.session.config.refresh_first_step_after
	_game._show_recruit("")
	_screen.settle()
	assert_eq(_flow.session.rules.refresh_cost(me), 2)
	_hover("right.gold")
	assert_has(_lines(), "4 short")
	assert_has(_lines(), "10 short")
	assert_has(_lines(), "1 to refresh, 5 for a tier 4 unit if one appears.")
	assert_eq(_flow.session.rules.refresh_cost(me), 2)


func test_max_tier_keeps_only_the_income_and_a_held_card_suppresses_the_tip() -> void:
	_flow.human().tier = _flow.session.config.max_tier
	_game._show_recruit("")
	_screen.settle()
	_hover("right.income")
	assert_true(_tip.visible)
	assert_has(_lines(), "5 kept + 7 income = 12 gold")
	assert_eq(_lines().size(), 3)
	_screen.show_leaderboard = true
	_hover("right.gold")
	assert_false(_tip.visible)
	_screen.show_leaderboard = false
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = _screen._frame.position + _screen.node_for("shop", 0).get_rect().get_center()
	press.pressed = true
	_screen._gui_input(press)
	_hover("right.gold")
	assert_true(_screen.is_holding())
	assert_false(_tip.visible)
	_screen._input.focus_lost()
	_screen.settle()
