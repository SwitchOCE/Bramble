extends GutTest
## A controlled opening in the ordinary market. The same starting copies and
## offers run through the controller, a fight and the accepted-input retry.

const Trial := preload("res://src/table/trial_recruit.gd")
const Practice := preload("res://src/table/practice_flow.gd")
const Controller := preload("res://src/table/trial_controller.gd")
const Shift := preload("res://src/table/shift_spells.gd")

var _cards: GameContent
var _flow: Practice
var _game: Controller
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
	_flow = _opening()
	_me = _flow.human()


func after_each() -> void:
	GameSettings.set_muted(_muted, false)
	GameSettings.set_drop_by_middle(_middle, false)
	# Let the last shop redraw retire its detached cards before GUT checks for orphans.
	await wait_process_frames(2)


func _opening(market := true) -> Practice:
	var play := Practice.new()
	play.content = _cards if market else Trial.content_for(Trial.SHIFT)
	play.game_seed = 14
	var session := play.content.new_session(play.game_seed)
	play.session = session
	Trial.install(session, Trial.SHIFT, true)
	var player := play.human()
	player.tier = 3
	player.gold = 1
	player.shop_units.append(&"fencing-master")
	player.shop_spells.append(Shift.ID)
	player.place(session.new_unit(session.library.get_card(&"hedge-knight"), false), 0)
	for id: StringName in [&"territorial", &"sp_sharpen", &"home-guard"]:
		player.hand.append(session.new_unit(session.library.get_card(id), false))
	for opponent: PlayerState in session.players.slice(1):
		var wall := session.new_unit(session.library.get_card(&"hedge-knight"), false)
		wall.stats.set_attack = 100
		wall.stats.set_health = 1000
		opponent.place(wall, 0)
	return play


func _start() -> void:
	_game = Controller.new()
	add_child_autofree(_game)
	_game.start(_flow)
	_screen = _game.recruit
	_screen.settle()


func _open_shop() -> void:
	_start()
	for kind: String in ["shop", "spell"]:
		var at := _screen.node_for(kind, 0).get_rect().get_center()
		_button(at, true, true)
		_button(at, false)
		_screen.settle()
	assert_eq(_me.gold, 0)
	assert_eq(_me.hand[3].def.id, &"fencing-master")
	assert_eq(_me.hand[4].def.id, Shift.ID)


func _button(at: Vector2, down: bool, twice := false) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at + _screen._frame.position
	event.pressed = down
	event.double_click = twice
	_screen._gui_input(event)


func _point(index: int) -> Vector2:
	var place := _screen.hand_place(index, _me.hand.size())
	return Vector2(place.x + _screen.node_for("hand", index).size.x / 2, place.y + 65)


func _move(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at + _screen._frame.position
	_screen._gui_input(event)


func _carry(from: int, to: Vector2) -> void:
	_move(_point(from))
	_button(_point(from), true)
	_move(to)


func _drag(from: int, to: Vector2) -> void:
	_carry(from, to)
	_button(to, false)
	_screen.settle()


func _tab(node: Node) -> String:
	return (node.get_node("ShiftTab").get_child(0) as GlassText).words


func test_inspecting_a_triple_reward_explains_how_to_claim_it() -> void:
	var session := _flow.session
	var card := session.library.get_card(&"territorial")
	_me.place(session.new_unit(card, false), 1)
	_me.shop_units[0] = card.id
	_start()
	var at := _screen.node_for("shop", 0).get_rect().get_center()
	_button(at, true, true)
	_button(at, false)
	_screen.settle()
	var index := _me.hand.size() - 1
	assert_eq(_me.hand[index].def.id, UnitLibrary.TRIPLE_REWARD_ID)
	var reward := _point(index)
	_move(reward)
	_button(reward, true)
	_button(reward, false)
	_screen.settle()
	assert_false(_screen.is_discovering())
	assert_eq(str(_screen.state.hand[index].text), "Drag onto the board to Discover a tier 4 unit.")
	_drag(index, _screen.slot_xy(0) + _screen.card_box() / 2)
	assert_true(_screen.is_discovering())
	assert_eq(_me.discover_options.size(), 3)
	for id: StringName in _me.discover_options:
		assert_eq(session.library.get_card(id).tier, 4)


func test_paid_reserve_swaps_once_gets_first_call_and_earns_credit_on_retry() -> void:
	_open_shop()
	var first := _me.hand[0]
	var spell := _me.hand[1]
	var second := _me.hand[2]
	var master := _me.hand[3]
	_drag(4, _point(3))
	assert_true(Shift.loaned(master))
	assert_eq(_tab(_screen.node_for("hand", 3)), "Waiting")
	assert_eq(CoreUtil.to_int(_screen.state.tier_up_drop), 0)
	var before := RecordState.state_hash(_flow.session)
	var actions := _flow.turns[0].size()
	var events := _flow.session.events.size()
	var board := FightSnapshot.units(_me.board)
	var at := _point(0)
	_carry(3, at)
	var preview := _screen._board._drop_preview
	assert_not_null(preview)
	assert_eq(_tab(preview.get_node("Position_0")), "Reserve 1")
	assert_eq(preview.get_node("Position_0/ShiftTab").get_child_count(), 2)
	assert_eq(_tab(preview.get_node("Position_3")), "Waiting")
	var ghost := preview.get_node("HandReturn") as GlassCard
	assert_eq(ghost.position.x, _screen.hand_place(3, 4).x)
	assert_eq(RecordState.state_hash(_flow.session), before)
	_button(at, false)
	_screen.settle()
	assert_null(_screen._board._drop_preview)
	assert_eq(_me.hand, [master, spell, second, first] as Array[Unit])
	assert_eq(FightSnapshot.units(_me.board), board)
	assert_eq(_me.gold, 0)
	assert_eq(_flow.turns[0].size(), actions + 1)
	assert_eq(
		CoreUtil.to_dict(_flow.turns[0][-1]),
		{"type": "swap_hand", "uid": master.uid, "target": first.uid}
	)
	assert_eq(_flow.session.events.size(), events + 1)
	assert_eq(str(_flow.session.events[-1].type), "swap_hand")
	assert_eq(str(_screen.state.shift_next), master.def.name)
	assert_eq(CoreUtil.to_int(_screen.state.tier_up_drop), 2)
	assert_eq(_tab(_screen.node_for("hand", 3)), "Waiting")
	var saved: Dictionary = RecordState.fight_players(_flow.session)[0]
	var next: Dictionary = saved.hand[0]
	assert_eq(CoreUtil.to_int(next.uid), master.uid)
	assert_true(Shift.loaned(FightSnapshot.restore_unit(next, _flow.session)))
	assert_eq(_flow.act({"type": "end_turn"}), "")
	var fight := _flow.finish_round()
	var called: Array[int] = []
	for event: Dictionary in fight.events:
		if event.type == "reserve" and event.side == fight.you_side and event.from_hand:
			called.append(CoreUtil.to_int(event.recruit_uid))
	assert_eq(called, [master.uid, second.uid] as Array[int])
	_flow.start_round()
	assert_false(Shift.loaned(master))
	assert_eq(CoreUtil.to_int(Trial.economy(_flow.session, _me).saved), 2)
	var retry := _opening()
	assert_eq(retry.repeat_before(_flow.turns, 2), "")
	assert_eq(CoreUtil.to_array(retry.last_fight.events), CoreUtil.to_array(fight.events))
	retry.start_round()
	assert_eq(RecordState.state_hash(retry.session), RecordState.state_hash(_flow.session))
	assert_eq(retry.turns, _flow.turns)


func test_misses_cancelled_drags_and_spells_never_exchange_units() -> void:
	_open_shop()
	var before := RecordState.state_hash(_flow.session)
	var actions := _flow.turns[0].size()
	_drag(4, _point(0))  # Second Shift cannot target an existing Reserve.
	_drag(1, _point(2))  # Sharpen needs a board unit.
	_drag(0, _point(1))  # No swap with a spell.
	_drag(0, _point(0) + Vector2(0, 15))
	_drag(0, Vector2(335, 1005))
	_carry(3, _point(0))
	_button(Vector2(_point(0).x, _screen._stage.size.y + 10), false)
	_screen.settle()
	for cancel: String in ["focus", "right", "escape"]:
		var at := _point(0)
		_carry(3, at)
		assert_eq(_tab(_screen._board._drop_preview.get_node("Position_2")), "Reserve 1")
		match cancel:
			"focus":
				_screen._input.focus_lost()
			"right":
				_screen.cancel_aim()
			"escape":
				var key := InputEventKey.new()
				key.keycode = KEY_ESCAPE
				key.pressed = true
				_game._unhandled_key_input(key)
		_button(at, false)
		_screen.settle()
		assert_null(_screen._board._drop_preview)
		assert_true((_screen.node_for("hand", 0).get_node("ShiftTab") as Control).visible)
	assert_eq(RecordState.state_hash(_flow.session), before)
	assert_eq(_flow.turns[0].size(), actions)
	var reserve := _me.hand[0]
	var starter := _me.board[0]
	_drag(0, _screen.slot_xy(0) + _screen.card_box() / 2)
	assert_same(_me.board[0], reserve)
	assert_same(_me.hand[0], starter)
	assert_eq(str(_flow.turns[0][-1].type), "play")


func test_grab_the_reserve_label_and_drop_it_on_the_other_label() -> void:
	_open_shop()
	_drag(4, _point(3))
	var master := _me.hand[3]
	var waiting := _screen.node_for("hand", 3).get_node("ShiftTab") as Control
	var first := _screen.node_for("hand", 0).get_node("ShiftTab") as Control
	var grip := waiting.get_global_rect().get_center() - _screen._frame.position
	var end := first.get_global_rect().get_center() - _screen._frame.position
	_button(grip, true)
	_move(end)
	assert_true(_screen._front.has_node("HandSwap"))
	_button(end, false)
	assert_same(_me.hand[0], master)


func test_grabbing_low_on_a_raised_card_still_reaches_the_hand_by_its_middle() -> void:
	_open_shop()
	GameSettings.set_drop_by_middle(true, false)
	var master := _me.hand[3]
	_move(_point(3))
	var unit := _screen.node_for("hand", 3)
	assert_lt(unit.position.y, _screen.geom("sill"))
	_button(Vector2(_point(3).x, 1050), true)
	var edge := Vector2(_point(0).x, 1077)
	_move(edge)
	for frame: int in 20:
		_screen._input.step(1.0 / 30.0)
	assert_true(_screen._front.has_node("HandSwap"))
	_button(edge, false)
	assert_same(_me.hand[0], master)


func test_full_hand_keeps_waiting_cards_and_uses_the_chosen_drop_point() -> void:
	var session := _flow.session
	for id: StringName in [&"needle-page", &"hedgerow-scout", &"husk-sentry", &"bugler"]:
		_me.hand.append(session.new_unit(session.library.get_card(id), false))
	var waiting := session.new_unit(session.library.get_card(&"harvest-piper"), false)
	_me.waiting_pile.append(waiting)
	_start()
	var first := _me.hand[0]
	var last := _me.hand[6]
	GameSettings.set_drop_by_middle(true, false)
	# Grip the right edge, then release in the gap. The middle still covers the unit.
	var grip := _point(6) + Vector2(_screen.node_for("hand", 6).size.x * 0.42, 0)
	var at := (_point(0) + _point(1)) * 0.5 - Vector2(0, 10)
	_button(grip, true)
	_move(at)
	assert_true(_screen._front.has_node("HandSwap"))
	_button(at, false)
	assert_same(_me.hand[0], last)
	assert_same(_me.hand[6], first)
	assert_eq(_me.waiting_pile, [waiting] as Array[Unit])
	assert_eq(_flow.turns[0].size(), 1)


func test_only_two_distinct_live_hand_units_in_an_open_market_can_swap() -> void:
	_flow.start_round()
	var a := _me.hand[0].uid
	var b := _me.hand[2].uid
	var swap := {"type": "swap_hand", "uid": a, "target": b}
	var before := RecordState.state_hash(_flow.session)
	assert_ne(_flow.session.act(0, swap), "")
	for bad: Variant in [a, _me.hand[1].uid, _me.board[0].uid, -1, b + 0.1, true, null]:
		assert_ne(_flow.act({"type": "swap_hand", "uid": a, "target": bad}), "")
	assert_ne(_flow.act({"type": "swap_hand", "uid": _me.hand[1].uid, "target": b}), "")
	_me.discover_options.append(&"needle-page")
	assert_ne(_flow.act(swap), "")
	_me.discover_options.clear()
	_me.recruit_choices.append(_me.board[0])
	assert_ne(_flow.act(swap), "")
	_me.recruit_choices.clear()
	assert_true(_flow.turns[0].is_empty())
	assert_eq(RecordState.state_hash(_flow.session), before)
	_flow.session.end_turn(0)
	assert_ne(_flow.act(swap), "")
	var prepared := _opening(false)
	prepared.start_round()
	assert_ne(prepared.act(swap), "")
	assert_true(prepared.turns[0].is_empty())
