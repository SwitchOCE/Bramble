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
	add_child(_app)
	await _app._choose(Trial.SHIFT, 1)
	var game := _app.screen as Game
	var original := game.flow
	var result := await _finish(game)
	assert(_matches_fight(result, original.session))
	var pick := result.featured
	var turn := CoreUtil.to_int(result.boards[pick]["turn"])
	var last := result.round_number
	assert(last > 1)
	await _click(result._stage, "Review fights")
	assert(result._review.state["boards"] == result.boards[pick]["boards"])
	if pick > 0:
		await _click(result._buttons, "Previous")
		assert(result._review.state["turn"] == turn - 1)
		await _click(result._buttons, "Next")
		assert(result._review.state["turn"] == turn)
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	get_tree().root.push_input(escape, true)
	assert(result._review == null and result._stage.visible)
	await _click(result._stage, "Retry turn %d" % turn)
	var retried := _app.screen as Game
	assert(retried._past_boards.size() == pick)
	assert(ViewAdapter.recruit_state(retried.flow) == _shops[turn])
	result = await _finish(retried)
	var late := result.round_number
	result.show_board(result.boards.size() - 1)
	await _click(result._buttons, "Retry turn %d" % late)
	var final := _app.screen as Game
	assert(ViewAdapter.recruit_state(final.flow) == _shops[late])
	result = await _finish(final)
	await _click(result._stage, "Play again")
	# A fresh field needs a few frames to prepare its opponents.
	for i: int in 40:
		if _app.screen is Game:
			break
		await get_tree().process_frame
	var fresh := _app.screen as Game
	assert(fresh != null)
	assert(fresh._past_boards.is_empty() and fresh.flow.session.round_number == 1)
	if OS.get_cmdline_user_args().has("--seed"):
		assert(fresh.flow.game_seed == original.game_seed)
	else:
		assert(fresh.flow.game_seed != original.game_seed)
	print("PASS: featured turn ", turn, " of ", last, ", late retry ", late, " and new game")
	get_tree().quit()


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
		assert(result._stage.has_node("Button_Play_again/Lit"))
	else:
		assert(result.lost and result._stage.has_node("Button_Retry_turn_%d/Lit" % turn["turn"]))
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
