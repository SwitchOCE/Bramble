extends GutTest
## Check both ends of a shop drop before paying. The second Barter in
## hand must survive a successful direct cast and every failed attempt.

const Trial := preload("res://src/table/trial_recruit.gd")
const Practice := preload("res://src/table/practice_flow.gd")
const Controller := preload("res://src/table/trial_controller.gd")
const Barter := preload("res://src/table/barter.gd")

var _controller: Controller
var _cards: GameContent
var _flow: Practice
var _screen: RecruitScreen
var _me: PlayerState
var _muted: bool
var _middle: bool


func before_all() -> void:
	_cards = Trial.content_for(Trial.SHIFT, true)


func before_each() -> void:
	_muted = GameSettings.muted()
	_middle = GameSettings.drop_by_middle()
	GameSettings.set_muted(true, false)
	GameSettings.set_drop_by_middle(false, false)
	_flow = Practice.new()
	_flow.content = _cards
	_flow.game_seed = 72
	var game := _cards.new_session(_flow.game_seed)
	Trial.install(game, Trial.SHIFT, true)
	_flow.session = game
	_me = _flow.human()
	_me.shop_units.append(&"wheat-raider")
	_me.shop_spells.append(Barter.ID)
	_me.hand.append(game.new_unit(_cards.library.get_card(Barter.ID), false))
	for slot: int in [0, 1]:
		var unit := game.new_unit(_cards.library.get_card(&"hedge-knight"), false)
		unit.bought_copies = int(slot == 0)
		_me.place(unit, slot)
	_controller = Controller.new()
	add_child_autofree(_controller)
	_controller.start(_flow)
	_screen = _controller.recruit
	_screen.settle()


func after_each() -> void:
	GameSettings.set_muted(_muted, false)
	GameSettings.set_drop_by_middle(_middle, false)
	await wait_process_frames(2)


func _button(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at + _screen._frame.position
	event.pressed = down
	_screen._gui_input(event)


func _move(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at + _screen._frame.position
	_screen._gui_input(event)


func _carry(slot: int, from_hand := false) -> Vector2:
	var offer := _screen.node_for("spell", 0).get_rect().get_center()
	if from_hand:
		var hand := _screen.hand_place(0, _me.hand.size())
		offer = Vector2(hand.x + _screen.card_box().x / 2, hand.y + 65)
	var target := _screen.node_for("board", slot).get_rect().get_center()
	_move(offer)
	_button(offer, true)
	_move(target)
	return target


func _preview_words() -> String:
	var label := _screen._board._drop_preview as GlassText
	assert_not_null(label)
	assert_lte(label.size.x, _screen.card_box().x - 10.0)
	var words := ""
	for part: Node in label.get_node("Words/Rules").get_children():
		words += (part as KeywordMark).words if part is KeywordMark else (part as GlassText).words
	return words


func test_hand_and_shelf_quote_the_live_trade_before_release() -> void:
	_screen.ask({"type": "buy", "index": 0, "slot": 2})
	_screen.settle()
	assert_eq(CoreUtil.to_int(_screen.state.tier_up_drop), 2)
	var before := RecordState.state_hash(_flow.session)
	var trade := "Give up Wheat Raider.\nDiscover a tier 3 unit.\nYour level discount drops by 2 gold."
	_carry(2)
	assert_eq(_preview_words(), trade)
	_move(_screen.node_for("board", 0).get_rect().get_center())
	assert_eq(_preview_words(), "Give up Hedge Knight.\nDiscover a tier 2 unit.")
	var miss := _screen.node_for("board", 1).get_rect().get_center()
	_move(miss)
	assert_null(_screen._board._drop_preview)
	_button(miss, false)
	_screen.settle()
	var target := _carry(2, true)
	assert_eq(_preview_words(), trade)
	assert_eq(RecordState.state_hash(_flow.session), before)
	_button(target, false)
	_screen.settle()
	assert_true(_screen.is_discovering())
	assert_null(_me.board[2])
	assert_eq(_me.gold, 2)
	assert_eq(CoreUtil.to_int(_screen.state.tier_up_drop), 0)
	for id: StringName in _me.discover_options:
		assert_eq(_cards.library.get_card(id).tier, 3)


func test_only_a_paid_starter_lights_and_the_new_purchase_is_cast() -> void:
	var original := _me.hand[0]
	var starter := _me.board[0]
	var before := RecordState.state_hash(_flow.session)
	var miss := _carry(1)
	assert_null(_screen._board._drop_preview)
	_button(miss, false)
	_screen.settle()
	assert_eq(RecordState.state_hash(_flow.session), before)
	assert_true(_flow.turns[0].is_empty())
	var target := _carry(0)
	var label := _screen._board._drop_preview as GlassText
	assert_not_null(label)
	assert_eq(label.words, "Trade for tier 2")
	assert_eq(RecordState.state_hash(_flow.session), before)
	_button(target, false)
	_screen.settle()
	assert_true(_screen.is_discovering())
	assert_eq(_me.gold, 4)
	assert_eq(_me.hand, [original] as Array[Unit])
	assert_null(_me.board[0])
	assert_eq(_flow.turns[0].size(), 2)
	assert_eq(CoreUtil.to_dict(_flow.turns[0][0]), {"type": "buy", "spell": true, "index": 0})
	assert_eq(
		CoreUtil.to_dict(_flow.turns[0][1]),
		{"type": "play", "slot": -1, "hand": 1, "target": starter.uid}
	)


func test_a_new_occupant_in_the_same_slot_cannot_be_traded_by_a_stale_drop() -> void:
	var target := _carry(0)
	var old := _me.board[0]
	_me.remove_from_board(old)
	var replacement := _flow.session.new_unit(old.def, false)
	replacement.bought_copies = 1
	_me.place(replacement, 0)
	var before := RecordState.state_hash(_flow.session)
	_button(target, false)
	assert_eq(RecordState.state_hash(_flow.session), before)
	assert_true(_flow.turns[0].is_empty())


func test_saving_is_allowed_and_clicking_a_target_quotes_the_same_discount() -> void:
	assert_eq(_controller._welcome._current(), Controller.Welcome.Step.MORE)
	_me.gold = 3
	_controller._show_recruit("")
	_screen.settle()
	_screen.ask({"type": "buy", "index": 0, "slot": 2})
	_screen.settle()
	assert_eq(_controller._welcome._current(), Controller.Welcome.Step.FIGHT)
	var before := RecordState.state_hash(_flow.session)
	_carry(2, true)
	var empty := _screen.slot_xy(3) + _screen.card_box() * 0.5
	_move(empty)
	_button(empty, false)
	_screen.settle()
	assert_true(_screen.is_aiming())
	var input := _screen._input as Controller.ShopCast
	assert_eq(input.barter_warning(_me.board[1].uid), "")
	var target := _screen.node_for("board", 2).get_rect().get_center()
	_move(target)
	_screen._tips.hover(target)
	var watcher := _screen._stage.get_node("ShiftClarity") as Controller.Clarity
	watcher._process(0.0)
	var hint := ""
	for child: Node in _screen._tips.details[0].get_children():
		if child is Label:
			hint += (child as Label).text
	assert_string_contains(hint, "Give up Wheat Raider.")
	assert_string_contains(hint, "Your level discount drops by 2 gold.")
	assert_eq(RecordState.state_hash(_flow.session), before)
	_button(target, true)
	_button(target, false)
	_screen.settle()
	assert_true(_screen.is_discovering())
	assert_null(_me.board[2])
	assert_eq((_screen._front.get_node("DiscoverPrompt") as GlassText).words, "Discover a unit")


func test_an_older_gain_takes_the_space_and_the_picker_says_so() -> void:
	var game := _flow.session
	while _me.hand.size() < game.rules.hand_limit(_me):
		_me.hand.append(game.new_unit(_cards.library.get_card(&"sp_sharpen"), false))
	var older := game.new_unit(_cards.library.get_card(&"hedge-knight"), false)
	_me.waiting_pile.append(older)
	_controller._show_recruit("")
	_screen.settle()
	_screen.ask({"type": "play", "slot": -1, "hand": 0, "target": _me.board[0].uid})
	_screen.settle()
	assert_same(_me.hand[-1], older)
	var title := _screen._front.get_node("DiscoverPrompt") as GlassText
	assert_string_contains(title.words, "Your pick waits for space in your hand")
	assert_lte(title.size.x, L1Layout.middle().size.x)
	_screen.ask({"type": "pick", "index": 0})
	assert_eq(_me.waiting_pile.size(), 1)
