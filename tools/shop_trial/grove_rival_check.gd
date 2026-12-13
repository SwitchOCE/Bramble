extends Node
## A full game, ordinary shop input, and a retry in the same field.

const App := preload("res://tools/shop_trial/trial.gd")
const Game := preload("res://tools/shop_trial/trial_controller.gd")
const Rival := preload("res://tools/shop_trial/grove_rival.gd")
const Results := preload("res://tools/shop_trial/practice_result.gd")
const SEED := 100

var _app := App.new()
var _game: Game


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_history()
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
	var session := flow.session
	var seen := {}
	var turn := -1
	while _app.screen == _game and session.round_number <= 10:
		if turn != session.round_number:
			turn = session.round_number
			var seat := session.opponent_of(GameFlow.HUMAN)
			_game.autoplay = false
			_game.recruit.settle()
			await _frames(3)
			var panel := _game._rival
			if seat < 0 or not seen.has(seat):
				assert(not panel.visible and panel._index == -1)
			else:
				var prior: int = seen[seat]
				assert(panel.visible and _game._past_boards[panel._index]["turn"] == prior)
				var words: Array[String] = []
				for child: Node in panel.get_children():
					if child is GlassText:
						words.append((child as GlassText).words)
						assert((child as Control).get_rect().end.x <= panel.size.x)
				assert(flow.name_of(seat) in words and flow.outcomes[prior] in words)
				if turn == 10:
					await _inspect(panel, prior)
					break
			seen[seat] = turn
			_game.autoplay = true
		await get_tree().process_frame
	assert(turn == 10 and not _game.autoplay)
	var last := _game._rival._index
	_game.autoplay = true
	while _app.screen == _game:
		await get_tree().process_frame
	var result := _app.screen as Results
	result.show_board(turn - 1)
	var retry := result._buttons.find_child("Button_Retry_turn_10", true, false) as Control
	await _click(retry.get_global_rect().get_center())
	_game = _app.screen as Game
	_game.recruit.settle()
	await _frames(3)
	assert(_game._past_boards.size() == 9 and _game._rival._index == last)
	assert(_game._rival.is_visible_in_tree())
	print(
		"PASS: specific rival, most recent past meeting, review, Escape, H, hover, drag and retry"
	)
	get_tree().quit()


func _history() -> void:
	var fights := [
		{"round": 1, "players": [0, 3]},
		{"round": 4, "players": [3, 0]},
		{"round": 5, "players": [1, 3]},
		{"round": 6, "players": [3, 0]},
		{"round": 8, "players": [0, 3]},
	]
	var boards := [{"turn": 1}, {"turn": 4}, {"turn": 6}, {"turn": 8}]
	assert(Rival.last_meeting(fights, boards, 3, 6) == 1)
	assert(Rival.last_meeting(fights, boards, 1, 6) == -1)
	assert(Rival.last_meeting(fights, boards, Matchmaking.GHOST, 6) == -1)
	assert(Rival.last_meeting(fights, [{"turn": 1}], 3, 6) == -1)


func _inspect(panel: Rival, prior: int) -> void:
	var before := ViewAdapter.recruit_state(_game.flow)
	var here := panel.get_global_rect().get_center()
	var expected := _game._past_boards[panel._index]
	await _click(here)
	assert(_game.phase == GameController.Phase.PAST_BOARDS)
	assert(_game._past_screen.state["turn"] == prior)
	assert(_game._past_screen.state["boards"] == expected["boards"])
	_key(KEY_ESCAPE)
	assert(_game.phase == GameController.Phase.RECRUIT)
	assert(ViewAdapter.recruit_state(_game.flow) == before)
	_key(KEY_H)
	await _frames(2)
	assert(not panel.visible)
	_key(KEY_H)
	await _frames(2)
	assert(panel.visible)
	var purchase := _game.flow.human().shop_units[0]
	var card := _game.recruit.node_for("shop", 0)
	var center := card.get_global_rect().get_center()
	_move(center)
	await _frames(15)
	assert(_game.recruit._tips.tip.visible and not panel.visible)
	_mouse(center, true)
	_move(here)
	await _frames(2)
	assert(_game.recruit.is_holding() and not panel.visible)
	_mouse(here, false)
	assert(_game.phase == GameController.Phase.RECRUIT)
	assert(not _game.recruit.is_holding())
	# The bare wood below the shop is a legal buy into hand. The link never owns that drop.
	assert(_game.flow.human().hand[-1].def.id == purchase)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _key(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		get_tree().root.push_input(event, true)


func _move(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_tree().root.push_input(motion, true)


func _mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	get_tree().root.push_input(event, true)


func _click(at: Vector2) -> void:
	_move(at)
	for down: bool in [true, false]:
		_mouse(at, down)
		await get_tree().process_frame
