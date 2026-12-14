extends Node
## Through the controller, buttons and keyboard. No player history or stored runs.

const App := preload("res://tools/shop_trial/trial.gd")
const Game := preload("res://tools/shop_trial/trial_controller.gd")
const Grove := preload("res://tools/shop_trial/grove_result.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")

var _app := App.new()
var _shops := {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Sound.table = {}
	_check_keyword_log()
	_check_level_question()
	add_child(_app)
	await _app._choose(Trial.SHIFT, 1)
	var game := _app.screen as Game
	var original := game.flow
	var result := await _finish(game)
	assert(_matches_fight(result, original.session))
	var previous := _check_finish(result)
	var pick := result.featured
	var turn := CoreUtil.to_int(result.boards[pick]["turn"])
	var last := result.round_number
	assert(last > 1)
	await _watch_featured(result, original.session)
	await _click(result._stage, "See boards")
	assert(result._review.state["boards"] == result.boards[pick]["boards"])
	if pick > 0:
		await _click(result._buttons, "Previous")
		assert(result._review.state["turn"] == turn - 1)
		await _click(result._buttons, "Watch fight")
		assert(result._rewatch.fight.state["turn"] == turn - 1)
		assert(not result._review.is_visible_in_tree())
		await _click(result._rewatch._buttons, "Back to boards")
		assert(result._review.is_visible_in_tree() and result._review.state["turn"] == turn - 1)
		await _click(result._buttons, "Next")
		assert(result._review.state["turn"] == turn)
	_key(KEY_ESCAPE)
	assert(result._review == null and result._stage.visible)
	await _click(result._stage, "Retry turn %d" % turn)
	var retried := _app.screen as Game
	assert(retried._past_boards.size() == pick)
	assert(ViewAdapter.recruit_state(retried.flow) == _shops[turn])
	result = await _finish(retried)
	assert(result.boards[result.featured]["turn"] >= turn)
	previous = _check_finish(result, previous)
	var late := result.round_number
	result.show_board(result.boards.size() - 1)
	await _click(result._buttons, "Watch fight")
	assert(result._rewatch.fight.state["turn"] == late)
	_key(KEY_ESCAPE)
	assert(result._review.visible and result._buttons.visible and result._rewatch == null)
	await _click(result._buttons, "Watch fight")
	_key(KEY_SPACE)
	assert(result._rewatch.fight.health_landed())
	await _click(result._rewatch._buttons, "Retry turn %d" % late)
	var final := _app.screen as Game
	assert(not is_instance_valid(result))
	assert(ViewAdapter.recruit_state(final.flow) == _shops[late])
	result = await _finish(final)
	assert(result.boards[result.featured]["turn"] >= late)
	_check_finish(result, previous)
	await _click(result._stage, "Play again")
	assert(not is_instance_valid(result))
	# A fresh field needs a few frames to prepare its opponents.
	for i: int in 40:
		if _app.screen is Game:
			break
		await get_tree().process_frame
	var fresh := _app.screen as Game
	assert(fresh != null)
	assert(fresh._past_boards.is_empty() and fresh.flow.session.round_number == 1)
	assert(_app._previous_finish.is_empty())
	if OS.get_cmdline_user_args().has("--seed"):
		assert(fresh.flow.game_seed == original.game_seed)
	else:
		assert(fresh.flow.game_seed != original.game_seed)
	print("PASS: featured turn ", turn, " of ", last, ", late retry ", late, " and new game")
	get_tree().quit()


static func _check_level_question() -> void:
	var events: Array[Dictionary] = [
		{"type": "upgrade", "round": 6, "player": 0, "tier": 3, "cost": 10},
		{"type": "upgrade", "round": 8, "player": 1, "tier": 4, "cost": 16},
		{"type": "upgrade", "round": 8, "player": 0, "tier": 4, "cost": 0},
		{"type": "buy", "round": 8, "player": 0, "price": 3},
	]
	assert(Grove._level_question(events, 8).is_empty())
	events.append({"type": "upgrade", "round": 8, "player": 0, "tier": 5, "cost": 17})
	assert(Grove._level_question(events, 8) == "Tier 5 cost you 17 gold. What else could you buy?")
	events.append({"type": "upgrade", "round": 8, "player": 0, "tier": 6, "cost": 26})
	assert(
		Grove._level_question(events, 8) == "2 levels cost you 43 gold. What else could you buy?"
	)
	events[-1].erase("cost")
	assert(Grove._level_question(events, 8).is_empty())


## Use the player's last board, even when the rest of the lobby played on.
static func _check_finish(result: Grove, previous := "") -> String:
	var turn := CoreUtil.to_int(result.boards[-1]["turn"])
	var line := "Turn %d" % turn
	if not previous.is_empty():
		line += "   ·   Last time, %s" % previous
	assert(_shown(result, line, 670))
	return "%s on turn %d" % [Grove.ordinal(result.your_place()), turn]


static func _shown(result: Grove, words: String, width: int) -> bool:
	for node: Node in result._stage.get_children():
		var line := node as GlassText
		if line != null and line.words == words:
			assert(line.mouse_filter == Control.MOUSE_FILTER_IGNORE and line.size.x <= width)
			return line.is_visible_in_tree()
	return false


## Spending Molt must not erase it from an earlier event when the same fight is played again.
static func _check_keyword_log() -> void:
	var events := [
		{"type": "combat_start", "boards": [[{"uid": 1, "slot": 0}], []]},
		{"type": "stats", "uid": 1, "keywords": ["locust_molt", "pigeon_guard_post"]},
		{"type": "status", "uid": 1, "status": "locust_molt", "on": false},
	]
	var before := events.duplicate(true)
	var replay := FightReplay.build({}, events, {})
	assert(replay.boards[0][0]["keywords"] == ["pigeon_guard_post"])
	assert(events == before)


func _watch_featured(result: Grove, session: GameSession) -> void:
	var boards := result.boards.duplicate(true)
	var history := result.history.duplicate(true)
	var index := 0
	for fight: Dictionary in session.fights:
		if GameFlow.HUMAN in fight["players"]:
			assert(boards[index]["turn"] == fight["round"])
			assert(is_same(result._recordings[index]["events"], fight["events"]))
			index += 1
	assert(index == boards.size() and index == result._recordings.size())
	var recording := result._recordings[result.featured].duplicate(true)
	await _click(result._stage, "Watch fight")
	var show := result._rewatch
	var held_replay: WeakRef = weakref(show._replay)
	var screen := show.fight
	var opening: Dictionary = boards[result.featured]
	assert(screen.state["boards"] == opening["boards"])
	assert(screen.speed == 1.0 and screen.is_playing())
	assert(screen._stage.has_node("SecondShift") and screen._stage.has_node("HandMeDown"))
	await _click(show._buttons, "Pause")
	var held := screen._clock
	await _click(show._buttons, "Speed 1×")
	assert(screen.speed == 2.0 and screen._clock == held)
	await _click(show._buttons, "Speed 2×")
	assert(screen.speed == 0.5)
	await _click(show._buttons, "Speed ½×")
	assert(screen.speed == 1.0)
	await _click(show._buttons, "Resume")
	assert(screen._clock > held)
	await _click(show._buttons, "Speed 1×")
	while screen.is_playing() or not screen.health_landed():
		await get_tree().process_frame
	var outcome: Dictionary = screen.state["moment"]["result"]
	assert(outcome["damage"] == recording["damage"])
	assert(outcome["winner"] == recording["events"][-1]["winner"])
	assert(screen.state["players"] == opening["players"])
	await _click(show._buttons, "Watch again")
	assert(screen.is_playing() and screen.state["boards"] == opening["boards"])
	await _click(show._buttons, "Skip")
	assert(screen.state["moment"]["result"] == outcome)
	_key(KEY_ESCAPE)
	await get_tree().process_frame
	assert(not is_instance_valid(show) and result._stage.visible)
	assert(held_replay.get_ref() == null)
	assert(result.boards == boards and result.history == history)
	assert(result._recordings[result.featured] == recording)


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	get_tree().root.push_input(event, true)


func _finish(game: Game) -> Grove:
	_shops.clear()
	game.autoplay = true
	while _app.screen == game:
		if game.phase == GameController.Phase.RECRUIT:
			var turn := game.flow.session.round_number
			if not _shops.has(turn):
				_shops[turn] = ViewAdapter.recruit_state(game.flow)
		await get_tree().process_frame
	return _app.screen as Grove


func _matches_fight(result: Grove, session: GameSession) -> bool:
	var turn := result.boards[result.featured]
	var found := false
	var champion := result.your_place() == 1
	var last_win := -1
	var losses: Dictionary[int, Dictionary] = {}
	for fight: Dictionary in session.fights:
		var seats: Array = fight["players"]
		if GameFlow.HUMAN not in seats:
			continue
		var winner := CoreUtil.to_int(fight["result"]["winner"])
		var left: Array = fight["result"]["survivors"][winner] if winner >= 0 else []
		if fight["loser"] == GameFlow.HUMAN:
			losses[fight["round"]] = fight
		elif winner >= 0:
			last_win = CoreUtil.to_int(fight["round"])
		if fight["round"] == turn["turn"]:
			assert(result.lost == (fight["loser"] == GameFlow.HUMAN))
			assert(result.survivors.size() == left.size())
			for unit: Dictionary in result.survivors:
				assert(unit["uid"] in left and unit["health"] > 0)
			found = true
	if champion or losses.is_empty():
		assert(not result.lost and (last_win == -1 or last_win == turn["turn"]))
		assert(result._level_prompt.is_empty())
		assert(result._stage.has_node("Button_Play_again/Lit"))
	else:
		assert(result.lost and result._stage.has_node("Button_Retry_turn_%d/Lit" % turn["turn"]))
		var prompt := Grove._level_question(session.events, CoreUtil.to_int(turn["turn"]))
		if not prompt.is_empty():
			assert(_shown(result, prompt, 788))
		var featured := result.featured
		for i: int in result.boards.size():
			var at := CoreUtil.to_int(result.boards[i]["turn"])
			result.featured = i
			var expected := Grove._level_question(session.events, at) if losses.has(at) else ""
			assert(result._level_prompt == expected)
		result.featured = featured
		for round_id: int in losses:
			if round_id <= 3 and turn["turn"] > 3:
				continue
			var remaining := Grove._remaining(_app.content, losses[round_id])
			assert(remaining.size() >= result.survivors.size())
			if remaining.size() == result.survivors.size():
				assert(Grove._health(remaining) >= Grove._health(result.survivors))
	return found


func _click(stage: Control, label: String) -> void:
	var button := stage.get_node("Button_" + label.replace(" ", "_")) as Control
	var at := button.get_global_rect().get_center()
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.global_position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		get_tree().root.push_input(event, true)
		await get_tree().process_frame
