extends Node
## Ordinary field, real controller and pointer events. Look at both sides of Retry turn 5.

const App := preload("res://tools/shop_trial/trial.gd")
const Game := preload("res://tools/shop_trial/trial_controller.gd")
const Practice := preload("res://tools/shop_trial/practice_flow.gd")
const Results := preload("res://tools/shop_trial/practice_result.gd")
const Keepsakes := preload("res://tools/shop_trial/grove_keepsakes.gd")
const ShopSoundCheck := preload("res://tools/shop_trial/grove_shop_sound_check.gd")
const SEED := 100

var _app := App.new()
var _game: Game


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Sound.table = {}
	add_child(_app)
	_app._turn = 1
	_app.content = App.Trial.content_for(App.Trial.SHIFT)
	_app._active_field = App.Field.new()
	var field := App.Field.full_seed(SEED, [])
	assert(_app._active_field.generate(_app.content, App.Trial.SHIFT, field) == "")
	var flow := _app._active_field.match_game(_app.content, App.Trial.SHIFT, SEED)
	_app._begin(flow, true)
	_game = _app.screen as Game
	assert(flow.require_keepsake_choice and _game._keepsakes._choice == null)
	await _advance_to(5)
	var offers := flow.keepsake_offers()
	assert(offers.size() == 2 and not _game._keepsakes.visible)
	var scout := await _inspect(flow)
	var picked := flow.auto_keepsake()
	await _take(picked)
	await _dwell(_next_portrait())
	assert(_game._glimpse.visible and _game._glimpse._fact == scout)
	assert(flow.turns[4] == [{"type": "keepsake", "id": String(picked)}])
	await _read_badge()
	await _click(L1Layout.rect("right.past_boards").get_center())
	assert(_game.phase == GameController.Phase.PAST_BOARDS)
	assert(not _game._keepsakes.is_visible_in_tree())
	_key(KEY_ESCAPE)
	assert(_game.phase == GameController.Phase.RECRUIT)
	await _advance_to(6)
	var progress := Keepsakes.progress(flow.human())
	assert(_game._keepsakes._progress == progress)
	await _read_badge()
	await _retry(6)
	assert(_game._keepsakes._choice == null and _game._keepsakes._progress == progress)
	assert(Keepsakes.chosen(_game.flow.human()) == picked)
	await _retry(5)
	var retry := _game.flow as Practice
	assert(retry.keepsake_offers() == offers and Keepsakes.chosen(retry.human()) == &"")
	await _take(offers[1] if picked == offers[0] else offers[0])
	await _read_badge()
	await _retry(5)
	var automatic := _game.flow as Practice
	var expected := automatic.auto_keepsake()
	await _advance_to(6)
	assert(Keepsakes.chosen(automatic.human()) == expected)
	assert(automatic.turns[4][0].type == "keepsake")
	await _horn()
	await _standard()
	_app.screen = null
	await ShopSoundCheck.close_match(_game)
	print(
		"PASS: Keepsake choice, board hover, progress, retries, autoplay, Horn and Last Standard."
	)
	get_tree().quit()


## Two possible first deaths and a reservist. Check the actual offer, then
## change the formation without triggering a loan or incrementing the total.
func _standard() -> void:
	var flow := Practice.new()
	flow.content = _app.content
	flow.session = flow.content.new_session(SEED)
	App.Trial.install(flow.session, App.Trial.SHIFT)
	flow.keepsakes_enabled = true
	for i: int in 4:
		flow.start_round()
		flow.finish_round()
	var me := flow.human()
	var game := flow.session
	me.place(game.new_unit(game.library.get_card(&"toothpick-ballista"), false), 0)
	me.place(game.new_unit(game.library.get_card(&"bumblebee"), false), 1)
	me.hand.append(game.new_unit(game.library.get_card(&"territorial"), false))
	_app._begin(flow, false)
	_game = _app.screen as Game
	_game.recruit.settle()
	var choice := _game._keepsakes._choice
	await _button(choice, "View_board")
	await _compare(flow)
	var pane := choice._previews[Keepsakes.STANDARD]
	var lines := PackedStringArray()
	for child: Node in pane.get_children():
		if child is GlassText:
			lines.append((child as GlassText).words)
	assert(_game._keepsakes._standard_example() in " ".join(lines))
	await _button(choice, "Choose_keepsake")
	await _take(Keepsakes.STANDARD)
	var ui := _game._keepsakes
	await _read_badge()
	assert(ui._example.contains("Territorial") and ui._example.contains("5 Attack"))
	assert(ui._example.contains("8 from Toothpick Ballista or 2 from Bumblebee"))
	assert("starting stats" in ui._example and "own Attack at death" in ui._example)
	var example := ui._example
	me.board[1].stats.turn_attack = 10
	me.board[1].stats.renown = 4
	me.board[0].stats.aura_attack = 8
	assert(ui._standard_example() == example and me.board[1].stats.turn_attack == 10)
	_game.request({"type": "to_hand", "slot": 0})
	assert(not ui._example.contains("Ballista") and ui._example.contains("2 from Bumblebee"))
	_game.request({"type": "play", "hand": 0, "slot": 2, "target": -1})
	assert("a summon or reservist" in ui._example and me.counter(Keepsakes.TOTAL) == 0)
	assert("starting stats" in ui._example and "own Attack at death" in ui._example)
	_game.recruit.settle()
	await _read_badge()


## A fixed Guard and one blocked space. The ordinary run above can offer any pair.
func _horn() -> void:
	var flow := Practice.new()
	flow.content = _app.content
	flow.session = flow.content.new_session(SEED)
	App.Trial.install(flow.session, App.Trial.SHIFT)
	flow.keepsakes_enabled = true
	_app._begin(flow, false)
	_game = _app.screen as Game
	var ui := _game._keepsakes
	var me := flow.human()
	assert(Keepsakes.grant(flow.session, me, Keepsakes.HORN))
	me.place(flow.session.new_unit(flow.content.library.get_card(&"hedge-knight"), false), 1)
	me.place(flow.session.new_unit(flow.content.library.get_card(&"wheat-raider"), false), 4)
	_game._show_recruit("")
	_game.recruit.settle()
	_move(ui.get_global_rect().get_center())
	await get_tree().process_frame
	assert(ui._open_slots == [5] and ui._hoppers[5].visible)
	assert(ui._hoppers[5].mouse_filter == Control.MOUSE_FILTER_IGNORE)
	_key(KEY_H)
	await get_tree().process_frame
	assert(ui._tip.visible and not ui._hoppers[5].visible)
	_key(KEY_H)
	_game.request({"type": "move", "from": 1, "to": 2})
	_game.recruit.settle()
	_move(ui.get_global_rect().get_center())
	await get_tree().process_frame
	assert(ui._open_slots == [5, 6] and ui._hoppers[5].visible and ui._hoppers[6].visible)
	_move(ui._hoppers[5].get_global_rect().get_center())
	await get_tree().process_frame
	assert(not ui._hoppers[5].visible and not ui._hoppers[6].visible)
	assert(_game.recruit._tips.hot == null and me.board_count() == 2)


func _inspect(flow: Practice) -> Dictionary:
	var choice := _game._keepsakes._choice
	var panel := _game._glimpse
	var before := RecordState.state_hash(flow.session)
	assert(not _game.recruit._counters.is_processing_input())
	await _dwell(_next_portrait())
	assert(not panel.visible)
	_key(KEY_H)
	assert(not _game.guidance and choice.visible)
	await _click(L1Layout.rect("right.settings").get_center())
	assert(_app.pause != null)
	_key(KEY_ESCAPE)
	assert(_app.pause == null and not choice.viewing_board())
	await _button(choice, "View_board")
	assert(choice.viewing_board())
	_key(KEY_ESCAPE)
	assert(_app.pause != null)
	_key(KEY_ESCAPE)
	assert(_app.pause == null and choice.viewing_board())
	for area: String in [
		"right.past_boards",
		"right.library",
		"right.end_turn",
		"right.counter",
		"shop.tier",
		"shop.refresh"
	]:
		await _click(L1Layout.rect(area).get_center())
	assert(_app.browser == null and _game.phase == GameController.Phase.RECRUIT)
	assert(_game.recruit._auras == null and flow.turns[4].is_empty())
	await _dwell(_next_portrait())
	assert(not panel.visible)
	_key(KEY_H)
	await _check_portraits()
	await _dwell(_next_portrait())
	assert(panel.visible)
	var scout := panel._fact.duplicate(true)
	await _compare(flow)
	assert(not panel.visible and panel._fact.is_empty())
	await _dwell(_next_portrait())
	assert(panel.visible and panel._fact == scout)
	await _button(choice, "Choose_keepsake")
	assert(not choice.viewing_board() and _game.recruit._tips.hot == null and not panel.visible)
	assert(flow.turns[4].is_empty() and RecordState.state_hash(flow.session) == before)
	return scout


func _next_portrait() -> Control:
	for row: Dictionary in _game.recruit.targets_of("player"):
		if row.card.next:
			return row.node
	return null


func _dwell(portrait: Control) -> void:
	_move(portrait.get_global_rect().get_center())
	await get_tree().process_frame
	_game._glimpse._process(Game.Glimpse.DWELL + 0.1)
	await get_tree().process_frame


func _check_portraits() -> void:
	var table := _game.recruit
	var panel := _game._glimpse
	var choice := _game._keepsakes._choice
	var back := choice.find_child("Button_Choose_keepsake", true, false) as Control
	var seats := table.targets_of("player")
	assert(seats.size() == 8)
	for row: Dictionary in seats:
		var portrait: Control = row.node
		await _dwell(portrait)
		assert(table._tips.tip.visible and panel.visible == row.card.next)
		var plate := table._tips.tip.get_child(0) as Control
		if panel.visible:
			assert(not panel.get_global_rect().intersects(plate.get_global_rect()))
		for pane: Control in [plate, panel]:
			if pane.visible:
				var bounds := pane.get_global_rect()
				assert(not bounds.intersects(back.get_global_rect()))
				for icon: Control in choice._icons.values():
					assert(not bounds.intersects(icon.get_global_rect()))


func _compare(flow: Practice) -> void:
	var choice := _game._keepsakes._choice
	var before := ViewAdapter.recruit_state(flow)
	var offers := flow.keepsake_offers()
	var card := _game.recruit.node_for("shop", 0)
	await _click(card.get_global_rect().get_center())
	assert(_game.recruit._tips.hot == card and not _game.recruit.is_holding())
	for id: StringName in offers:
		var icon := choice._icons[id]
		var tip := choice._previews[id]
		_move(icon.get_global_rect().get_center())
		await get_tree().process_frame
		assert(tip.is_visible_in_tree() and not _game.recruit._tips.tip.visible)
		assert(tip.get_global_rect().position.x >= L1Layout.number("panel.x"))
		assert(tip.get_global_rect().end.y < L1Layout.number("hand.y"))
		assert(tip.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		await _click(icon.get_global_rect().get_center())
		assert(choice.viewing_board() and tip.visible and not _game.recruit.is_holding())
		for other: StringName in offers:
			assert(choice._previews[other].visible == (id == other))
	_move(card.get_global_rect().get_center())
	await get_tree().process_frame
	assert(_game.recruit._tips.hot == card and _game.recruit._tips.tip.visible)
	for id: StringName in offers:
		assert(not choice._previews[id].visible)
	assert(flow.turns[4].is_empty() and Keepsakes.chosen(flow.human()) == &"")
	assert(offers == flow.keepsake_offers() and before == ViewAdapter.recruit_state(flow))


func _take(id: StringName) -> void:
	var ui := _game._keepsakes
	var notice := str(_game.recruit.state["message"])
	await _button(ui._choice, String(id))
	assert(ui._choice == null and _game.recruit._counters.is_processing_input())
	assert(Keepsakes.chosen(_game.flow.human()) == id and ui.visible)
	assert(_game.recruit.state["message"] == notice and ui.opening_notice.is_empty())


func _read_badge() -> void:
	var ui := _game._keepsakes
	assert(ui.get_rect().position.y > L1Layout.rect("right.auras").end.y)
	assert(ui.get_rect().end.y < L1Layout.rect("right.past_boards").position.y)
	_move(ui.get_global_rect().get_center())
	await get_tree().process_frame
	assert(ui._tip.visible and ui._progress == Keepsakes.progress(_game.flow.human()))
	assert(ui._tip.get_global_rect().end.x < ui.get_global_rect().position.x)
	assert(ui._tip.get_global_rect().position.y >= 0)
	_move(Vector2(365, 720))
	await get_tree().process_frame
	assert(not ui._tip.visible)


func _advance_to(turn: int) -> void:
	_game.autoplay = true
	while _game.flow.session.round_number < turn:
		await get_tree().process_frame
	_game.autoplay = false
	_game.recruit.settle()
	for frame: int in 30:
		await get_tree().process_frame


func _retry(turn: int) -> void:
	_game.autoplay = true
	while _app.screen == _game:
		await get_tree().process_frame
	var result := _app.screen as Results
	result.show_board(turn - 1)
	await _button(result._buttons, "Retry_turn_%d" % turn)
	_game = _app.screen as Game
	assert(_game.flow.session.round_number == turn)
	_game.recruit.settle()


func _key(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		get_tree().root.push_input(event, true)


func _button(parent: Control, label: String) -> void:
	var button := parent.find_child("Button_" + label, true, false) as Control
	assert(button.is_visible_in_tree())
	await _click(button.get_global_rect().get_center())


func _move(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	get_tree().root.push_input(event, true)


func _click(at: Vector2) -> void:
	_move(at)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.global_position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		get_tree().root.push_input(event, true)
		await get_tree().process_frame
