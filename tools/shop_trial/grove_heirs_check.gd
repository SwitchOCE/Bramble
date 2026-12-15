extends "res://tools/shop_trial/grove_links_check.gd"
## Read the same giver before pickup, over a different slot and in a real fight.

const Clarity := preload("res://src/table/shift_clarity.gd")


func _run() -> void:
	Sound.table = {}
	GameSettings.set_drop_by_middle(false, false)
	_start(Trial.SHIFT)
	var runner := _unit(&"horde-runner")
	_me.place(runner, 0)
	_refresh()
	_point(0)
	assert(_game._guide._gift == null)
	_me.place(_unit(&"bell-ringer"), 5)
	_me.place(_unit(&"parish-standard-bearer"), 6)
	_refresh()
	var before := RecordState.state_hash(_game.flow.session)
	_point(0)
	var ribbon := _game._guide._gift
	assert(ribbon.inspecting and ribbon.modulate.a == 0)
	ribbon._process(0.10)
	assert(ribbon.modulate.a == 0)
	_read([5], 6)
	assert("nearest Mouse gains 6 Attack this fight" in _words())
	assert("3 from this unit + 3 from Bell-ringer" in _words())
	_controls()
	assert(RecordState.state_hash(_game.flow.session) == before)

	runner.stats.perm_attack = 4
	_me.place(_unit(&"widow-thimble"), 4)
	_refresh()
	_point(0)
	_read([4, 5], 10)
	assert("2 nearest Mice each gain 10 Attack this fight" in _words())
	assert("Widow Thimble shares the gift" in _words())
	assert("7 from this unit + 3 from Bell-ringer" in _words())
	assert("to the nearest Mouse" not in _screen.state.board[0].text)
	_drag_board(0)
	_game._guide._sync()
	assert(not _game._guide._gift.inspecting and _game._guide._gift._paths.size() == 2)
	_move(3)
	_game._guide._sync()
	assert(_game._guide._gift._heirs == [6, 5])
	_screen._input.release(_screen._pointer)
	_screen.settle()
	_game._guide._sync()
	assert(_game._guide._gift == null and _me.board[3] == runner)
	_point(3)
	_read([6, 5], 10)
	_point(6)
	assert(_game._guide._gift == null)
	_me.place(_unit(&"dirge-singer"), 1)
	_refresh()
	_point(3)
	_read([6, 5], 10)
	assert("first gift" in _words())
	_game.queue_free()
	_start(Trial.SHIFT)
	_stacked_gifts()
	_game.queue_free()
	_start(Trial.SHIFT)
	_start_of_fight()
	print("PASS: inspect, H, Alt, pickup, moved heirs, repeats, permanent gifts and Parish.")
	get_tree().quit()


func _point(slot: int, mark: String = "") -> void:
	var node := _screen.node_for("board", slot)
	_screen._pointer = node.get_rect().get_center()
	if not mark.is_empty():
		_screen._pointer = node.position + (node.get_node(mark) as Control).get_rect().get_center()
	_screen._tips.hover(_screen._pointer)
	assert(_screen._tips.hot == node)
	(_screen._stage.get_node("ShiftClarity") as Clarity)._process(0)
	_game._guide._sync()


func _words() -> String:
	var box := _screen._tips.details[0]
	assert(box.name == "ShiftDetails" and box.scale == Vector2.ONE)
	var lines := PackedStringArray()
	for child: Control in box.get_children():
		assert(Rect2(Vector2.ZERO, box.size).encloses(child.get_rect()))
		if child is Label:
			lines.append((child as Label).text)
	return " ".join(lines)


func _read(slots: Array, attack: int) -> void:
	var gift := _game._guide._gift
	assert(gift.inspecting and gift._heirs == slots and gift._paths.is_empty())
	gift._process(0.35)
	assert(gift.modulate.a == 1 and not gift.is_processing())
	assert(gift.get_child_count() == slots.size() + 1)
	var labels: Array[Rect2] = []
	for child: GlassText in gift.get_children():
		assert(child.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		if child.get_index() > 0:
			var slot: int = slots[child.get_index() - 1]
			assert(child.words == "+%d Attack" % attack)
			assert(absf(child.get_rect().get_center().x - gift._center(slot).x) < 1)
		for other: Rect2 in labels:
			assert(not child.get_rect().intersects(other))
		labels.append(child.get_rect())
	var tip := _screen._tips.tip
	for panel: Control in tip.get_children():
		var bounds := Rect2(tip.position + panel.position, panel.size * panel.scale)
		assert(RecruitTips.window_rect().grow(0.01).encloses(bounds))
		for i: int in GlassScreen.BOARD_SLOTS:
			var place := Rect2(_screen.slot_xy(i), _screen.card_box())
			assert(not place.grow(12).intersects(bounds))


func _controls() -> void:
	var tip := _screen._tips.tip
	var reading := tip.position
	_toggle()
	assert(_game._guide._gift == null and tip.position == reading)
	_toggle()
	assert(tip.position == reading)
	_point(0, "Pill_0")
	assert(_screen._tips._icon_mark.words == "Molt" and _game._guide._gift == null)
	_point(0, "Pill_1")
	assert(_screen._tips._icon_mark.words == "Hand-me-down")
	_read([5], 6)
	assert("nearest Mouse gains 6 Attack this fight" in _words())
	GlassTips._alt_held = true
	_point(0)
	assert(_screen._tips._previewing and _game._guide._gift == null)
	assert("Bell-ringer" not in _words())
	GlassTips._alt_held = false
	_point(0)
	_read([5], 6)
	_screen.forget_pointer()
	_screen._tips.follow(_screen._pointer)
	_game._guide._sync()
	assert(_game._guide._gift == null)
	_point(0)
	_screen.hide()
	_game._guide._sync()
	assert(_game._guide._gift == null)
	_screen.show()


func _stacked_gifts() -> void:
	_me.place(_unit(&"hedgerow-scout"), 0)
	_me.place(_unit(&"widow-thimble", true), 1)
	_me.place(_unit(&"bell-ringer"), 2)
	_me.place(_unit(&"bell-ringer", true), 4)
	_me.place(_unit(&"old-mother-needle"), 5)
	_refresh()
	_point(0)
	_read([1, 4, 2], 12)
	assert("3 nearest Mice each gain 12 Attack permanently" in _words())
	assert("3 from this unit + 9 from 2 Bell-ringers" in _words())
	var slots: Array[int] = []
	for event: Dictionary in _fight().events:
		if event.type == "buff" and event.side == 0:
			assert(event.permanent)
			slots.append(event.slot)
	assert(slots == [1, 4, 2])


func _start_of_fight() -> void:
	var bell := _unit(&"bell-ringer")
	_me.place(bell, 0)
	_me.place(_unit(&"parish-standard-bearer"), 1)
	_me.place(_unit(&"armsbearer"), 4)
	_me.slots[0].renown = 2
	_refresh()
	_point(0)
	_read([1], 3)
	assert(bell.attack() == 8 and "Parish Standard-bearer" in _words())
	assert("own Attack (3) this fight" in _words())
	assert("from Bell-ringer" not in _words())
	var totals: Array[int] = []
	for event: Dictionary in _fight().events:
		if event.type == "buff" and event.side == 0 and event.slot == 1:
			totals.append(event.attack)
	# Parish adds 6 to both Mice. Bell now gives 9, still excluding its loan and Renown.
	assert(totals == [15, 24])


func _fight() -> Combat:
	var session := _game.flow.session
	var enemy := session.player(1)
	var wall := _unit(&"harvest-piper")
	wall.stats.set_attack = 100
	wall.stats.set_health = 1000
	enemy.place(wall, 0)
	session.config.attack_limit = 1
	var fight := Combat.create(
		session.geometry, session.config, session.registry, session.library, 1
	)
	# Write back to this test player so the log distinguishes a permanent gift.
	fight.run([_me.board, enemy.board], [0, 1], [_me, enemy], [true, false])
	return fight
