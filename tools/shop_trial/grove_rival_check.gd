extends Node
## A full game, ordinary shop input, and a retry in the same field.

const App := preload("res://tools/shop_trial/trial.gd")
const Game := preload("res://tools/shop_trial/trial_controller.gd")
const Rival := preload("res://tools/shop_trial/grove_rival.gd")
const Results := preload("res://tools/shop_trial/practice_result.gd")
const Keeps := preload("res://tools/shop_trial/grove_keepsakes.gd")
const SEED := 105
const FIELD := 1800
const TURN := 12

var _app := App.new()
var _game: Game


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_history()
	_effects()
	Sound.table = {}
	add_child(_app)
	_app._turn = 1
	_app.content = App.Trial.content_for(App.Trial.SHIFT)
	_app._active_field = App.Field.new()
	assert(_app._active_field.generate(_app.content, App.Trial.SHIFT, FIELD) == "")
	var flow := _app._active_field.match_game(_app.content, App.Trial.SHIFT, SEED)
	_app._begin(flow, true)
	_game = _app.screen as Game
	var session := flow.session
	var seen := {}
	var turn := -1
	for frame: int in 1000:
		if not is_instance_valid(_game) or _app.screen != _game or session.round_number > TURN:
			break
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
				if prior < App.Practice.Choice.TURN:
					assert(panel._fact.is_empty() and panel.size.y == Rival.PLAIN)
				if turn == TURN:
					assert(prior == 7)
					assert(
						panel._fact == {"id": Keeps.STANDARD, "unit": "territorial", "amount": 6}
					)
					assert("Their Territorial" in words and "borrowed 6 Attack." in words)
					assert(panel.has_node(String(Keeps.STANDARD)))
					assert(panel.size.y == Rival.PLAIN + Rival.EXTRA)
					await _inspect(panel, prior)
					break
			seen[seat] = turn
			_game.autoplay = true
		await get_tree().process_frame
	assert(is_instance_valid(_game) and turn == TURN and not _game.autoplay)
	var last := _game._rival._index
	var fact := _game._rival._fact
	_game.autoplay = true
	for frame: int in 1000:
		if _app.screen is Results:
			break
		await get_tree().process_frame
	var result := _app.screen as Results
	assert(result != null)
	result.show_board(turn - 1)
	var retry := result._buttons.find_child("Button_Retry_turn_%d" % turn, true, false) as Control
	assert(retry != null)
	await _click(retry.get_global_rect().get_center())
	_game = _app.screen as Game
	_game.recruit.settle()
	await _frames(3)
	assert(_game._past_boards.size() == TURN - 1 and _game._rival._index == last)
	assert(_game._rival.is_visible_in_tree() and _game._rival._fact == fact)
	print(
		"PASS: rival's last visible reward, quiet rematches, review, Escape, H, hover, drag and retry"
	)
	get_tree().quit()


func _history() -> void:
	var loan := {
		"type": "stats",
		"side": 1,
		"mechanic": Keeps.STANDARD,
		"id": "private",
		"standard_attack": 10,
		"attack": 14
	}
	var mark := {"type": "death", "side": 0, "standard_attack": 5}
	var fights := [
		{"round": 1, "players": [0, 3], "events": [loan]},
		{"round": 4, "players": [3, 0], "events": [mark, loan]},
		{"round": 5, "players": [1, 3], "events": [loan]},
		{"round": 6, "players": [3, 0]},
		{"round": 8, "players": [0, 3]},
	]
	var boards := [{"turn": 1}, {"turn": 4}, {"turn": 6}, {"turn": 8}]
	assert(Rival.last_meeting(fights, boards, 3, 6) == 1)
	assert(Rival.last_meeting(fights, boards, 1, 6) == -1)
	assert(Rival.last_meeting(fights, boards, Matchmaking.GHOST, 6) == -1)
	assert(Rival.last_meeting(fights, [{"turn": 1}], 3, 6) == -1)
	assert(Rival.recall(fights, 3, 1) == {"id": Keeps.STANDARD, "unit": "private", "amount": 10})
	# Turn 4 has a mark for the rival but the only loan was ours. No older highlight.
	assert(Rival.recall(fights, 3, 4).is_empty())
	assert(Rival.recall(fights, 3, 5).is_empty() and Rival.recall(fights, 3, 6).is_empty())


func _effects() -> void:
	var horn := [
		{"type": "trigger", "side": 0, "uid": -1, "mechanic": Keeps.HORN},
		{"type": "summon", "side": 0, "id": "hopper", "source_uid": 12},
		{"type": "summon", "side": 0, "id": "hopper", "source_uid": 37},
		{"type": "summon", "side": 0, "id": "hopper", "source_uid": 12},
		{"type": "player_counter", "side": 0, "key": Keeps.TOTAL, "value": 6, "source_uid": 12}
	]
	assert(Rival._effect(horn, 0) == {"id": Keeps.HORN, "amount": 2})
	assert(Rival._effect(horn.slice(0, -1), 0).is_empty())
	var shell := [
		{"type": "reserve", "side": 0, "uid": 2, "id": "husk-sentry", "from_hand": true},
		{"type": "trigger", "side": 0, "uid": -1, "mechanic": Keeps.SHELL},
		{"type": "uses", "side": 0, "uid": 2, "key": Keeps.Locust.MOLT, "source_uid": -1}
	]
	assert(Rival._effect(shell, 0) == {"id": Keeps.SHELL, "unit": "husk-sentry"})
	assert(Rival._effect(shell.slice(1), 0).is_empty())
	var crest := [
		{"type": "trigger", "side": 1, "uid": -1, "mechanic": Keeps.CREST},
		{"type": "renown", "side": 1, "source_uid": -1, "amount": 2, "permanent": false}
	]
	assert(Rival._effect(crest, 1).is_empty())
	crest[1]["permanent"] = true
	assert(Rival._effect(crest, 1) == {"id": Keeps.CREST, "amount": 2})


func _inspect(panel: Rival, prior: int) -> void:
	var before := ViewAdapter.recruit_state(_game.flow)
	var here := panel.get_global_rect().get_center() + Vector2(0, panel.size.y * 0.5 - 27)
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
