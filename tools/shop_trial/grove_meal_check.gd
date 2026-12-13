extends "res://tools/shop_trial/grove_ribbon_ui_check.gd"
## Run at --fixed-fps 60. Add -- --ribbon for the simultaneous warning.


func _run() -> void:
	Sound.table = {}
	GameSettings.set_drop_by_middle(false, false)
	await _board_sales()
	await _hand_sales()
	print("PASS: meals, golden, Renown, cancel, H, both drop modes and death effects.")
	get_tree().quit()


func _board_sales() -> void:
	var flow := _practice()
	var me := flow.human()
	var gorger := flow.session.library.get_card(&"gorger")
	me.place(flow.session.new_unit(gorger, false), 0)
	me.place(flow.session.new_unit(gorger, true), 1)
	me.slots[0].renown = 4
	me.place(flow.session.new_unit(flow.session.library.get_card(&"hedgerow-scout"), false), 4)
	_start(flow)
	await _frames(25)
	var shop := _center("shop", 0)
	var from := _center("board", 0)
	var hash_before := RecordState.state_hash(flow.session)
	assert(me.board[0].stats.attack() == 9 and me.board[0].stats.max_health() == 11)
	var scout := _center("board", 4)
	await _hold(scout, shop)
	_expect_meal(0, "+3/+10")
	await _drop(scout)
	assert(not _game._meal.visible)
	await _hold(from, shop)
	_expect_meal(1, "+10/+14")
	await _shot("meal-board")
	_toggle()
	await _frames(3)
	assert(not _game._meal.visible and _screen.is_holding())
	_toggle()
	await _frames(3)
	_expect_meal(1, "+10/+14")
	_move(from)
	await _frames(3)
	assert(not _game._meal.visible)
	await _drop(from)
	assert(RecordState.state_hash(flow.session) == hash_before and flow.turns[-1].is_empty())
	await _hold(from, shop)
	_expect_meal(1, "+10/+14")
	await _drop(shop)
	assert(not _game._meal.visible and me.board[0] == null)
	assert(me.board[1].stats.perm_attack == 10 and me.board[1].stats.perm_health == 14)
	await _hold(_center("board", 4), shop)
	_expect_meal(1, "")
	await _drop(shop)
	assert(not _game._meal.visible and me.board[1].stats.perm_attack == 10)
	await _hold(_center("board", 1), shop)
	assert(not _game._meal.visible)
	await _drop(shop)
	await close_match(_game)


func _hand_sales() -> void:
	GameSettings.set_drop_by_middle(true, false)
	var flow := _practice()
	var me := flow.human()
	var session := flow.session
	if Keeps.Ribbon.enabled():
		assert(Keeps.grant(session, me, Keeps.RIBBON))
	var scout := session.library.get_card(&"hedgerow-scout")
	me.place(session.new_unit(session.library.get_card(&"granary-glutton"), true), 0)
	me.place(session.new_unit(session.library.get_card(&"gorger"), false), 2)
	me.place(session.new_unit(scout, false), 5)
	me.hand.append(session.new_unit(scout, false))
	me.hand.append(session.new_unit(session.library.get_card(&"green-recruit"), false))
	me.hand.append(session.new_unit(session.library.get_card(&"second-shift"), false))
	_start(flow)
	await _frames(25)
	var shop := _center("shop", 0)
	var spell := _hand_top(2)
	await _hold(spell, shop)
	assert(not _game._meal.visible)
	await _drop(spell)
	var start := _hand_top(0)
	await _hold(start, shop)
	_expect_meal(2, "+3/+10")
	await _drop(shop)
	assert(not _game._meal.visible)
	assert(me.board[2].stats.perm_attack == 3 and me.board[2].stats.perm_health == 10)
	var hash_before := RecordState.state_hash(session)
	await _hold(_hand_top(0), shop)
	_expect_meal(0, "+4/+4")
	if Keeps.Ribbon.enabled():
		var view := _game._keepsakes._ribbon
		assert(_caption(view, 1) == "Unmark Hedgerow Scout")
		print("PASS: Ribbon warning with Glutton.")
	await _shot("meal-glutton")
	assert(RecordState.state_hash(session) == hash_before and me.board_count() == 3)
	await _drop(shop)
	assert(not _game._meal.visible and me.board_count() == 4)
	assert(me.board[0].stats.perm_attack == 4 and me.board[0].stats.perm_health == 4)
	assert(me.board[2].stats.perm_attack == 3 and me.board[2].stats.perm_health == 10)
	await close_match(_game)


func _hand_top(index: int) -> Vector2:
	var rect := _screen.node_for("hand", index).get_global_rect()
	return rect.position + Vector2(rect.size.x / 2, 45)


func _hold(from: Vector2, to: Vector2) -> void:
	_move(from)
	_button(from, true)
	_move(to)
	await _frames(12)
	assert(_screen.is_holding())


func _expect_meal(slot: int, gain: String) -> void:
	var meal := _game._meal
	assert(meal.is_visible_in_tree() and meal.position == _screen.slot_xy(slot))
	assert(meal._title.words == ("Already ate" if gain.is_empty() else "Eats"))
	assert(meal._gain.words == gain and meal._gain.visible != gain.is_empty())
	for label: GlassText in [meal._gain, meal._title]:
		assert(label.mouse_filter == Control.MOUSE_FILTER_IGNORE and label.size.x <= meal.size.x)
