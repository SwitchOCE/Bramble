extends "res://tools/shop_trial/grove_rival_check.gd"
## Revisit a completed fight while the player has already acted in this shop.


func _run() -> void:
	await _review_match(104, 1832, 11, 7)


func _review_match(seed_value: int, field: int, stop: int, prior: int) -> void:
	Sound.table = {}
	add_child(_app)
	_app._turn = 1
	_app.content = App.Trial.content_for(App.Trial.SHIFT)
	_app._active_field = App.Field.new()
	assert(_app._active_field.generate(_app.content, App.Trial.SHIFT, field) == "")
	var flow := _app._active_field.match_game(_app.content, App.Trial.SHIFT, seed_value)
	_app._begin(flow, true)
	_game = _app.screen as Game
	while _app.screen == _game and flow.session.round_number < stop:
		await get_tree().process_frame
	assert(_app.screen == _game)
	_game.autoplay = false
	_game.recruit.settle()
	await _frames(3)
	var frozen := flow.human().frozen
	await _click(L1Layout.rect("shop.freeze").get_center())
	assert(flow.human().frozen != frozen)
	await _settle("shop")
	var before := ViewAdapter.recruit_state(flow)
	var uid := flow.session._next_uid
	var boards := _game._past_boards.duplicate(true)
	var played := flow.session.fights.duplicate(true)
	var actions := flow.turns.duplicate(true)
	var panel := _game._rival
	assert(panel.visible and boards[panel._index]["turn"] == prior)
	var review := panel.get_global_rect().get_center() + Vector2(0, panel.size.y * 0.5 - 27)
	await _click(review)
	var screen := _game._past_screen
	assert(screen.state == boards[panel._index] and not _game.recruit.can_process())
	await _settle("boards")
	_check_layout(screen, _game._past_controls)
	await _press(_game._past_controls, "Previous")
	assert(screen.state["turn"] == prior - 1)
	await _settle("previous")
	await _press(_game._past_controls, "Next")
	assert(screen.state["turn"] == prior)
	await _playback(screen, prior)
	await _press(_game._past_controls, "Watch fight")
	_key(KEY_ESCAPE)
	assert(_game._rewatch == null and screen.is_visible_in_tree() and screen.can_process())
	_key(KEY_ESCAPE)
	assert(_game.phase == GameController.Phase.RECRUIT and _app.pause == null)
	await _click(review)
	await _press(_game._past_controls, "Watch fight")
	await _press(_game._rewatch._buttons, "Back to shop")
	await _settle("return")
	assert(_game._rewatch == null and _game._past_screen == null)
	assert(_game.phase == GameController.Phase.RECRUIT and _game.recruit.can_process())
	assert(_game.recruit.is_visible_in_tree() and panel.visible)
	await _browse_history(stop)
	assert(ViewAdapter.recruit_state(flow) == before and flow.session._next_uid == uid)
	assert(_game._past_boards == boards and flow.session.fights == played and flow.turns == actions)
	await _after_retry(stop)
	print("PASS: shop ", stop, ", turn ", prior, ", replay controls, menu, history and retry")
	get_tree().quit()


func _playback(screen: FightScreen, prior: int) -> void:
	await _press(_game._past_controls, "Watch fight")
	var replay := _game._rewatch
	var active := replay.fight
	assert(not screen.is_visible_in_tree() and not screen.can_process())
	assert(active.state["turn"] == prior and active.state["boards"] == screen.state["boards"])
	assert(replay.retry_requested.get_connections().is_empty())
	await _frames(12)
	await _press(replay._buttons, "Pause")
	var frame := active._clock
	await _settle("paused")
	_check_layout(active, replay._buttons)
	await _press(replay._buttons, "Speed 1×")
	assert(active.speed == 2.0 and active._clock == frame)
	_key(KEY_TAB)
	assert(active.show_leaderboard and not screen.show_leaderboard)
	_key(KEY_TAB)
	_key(KEY_H)
	_key(KEY_G)
	_key(KEY_F8)
	assert(not _game.autoplay and _game.guidance and _game.quiet)
	await _click(L1Layout.rect("right.end_turn").get_center())
	await _click(_app.cog.get_global_rect().get_center())
	assert(_app.pause != null and not active.can_process())
	_key(KEY_SPACE)
	_key(KEY_ESCAPE)
	assert(_app.pause == null and active.can_process() and active._clock == frame)
	await _press(replay._buttons, "Resume")
	assert(active._clock > frame)
	_key(KEY_SPACE)
	var result: Dictionary = active.state["moment"]["result"]
	var record := _game._recording(prior)
	assert(record["damage"] == result["damage"] and active.health_landed())
	await _settle("result")
	await _press(replay._buttons, "Watch again")
	assert(active.is_playing() and active.state["boards"] == screen.state["boards"])
	await _press(replay._buttons, "Back to boards")
	assert(not is_instance_valid(replay) and _game._rewatch == null)
	assert(screen.state["turn"] == prior and screen.is_visible_in_tree() and screen.can_process())
	await _settle("back")


func _browse_history(turn: int) -> void:
	await _click(L1Layout.rect("right.past_boards").get_center())
	var screen := _game._past_screen
	assert(screen.state["turn"] == turn - 1 and not _game._past_controls.has_node("Button_Next"))
	await _settle("latest")
	for earlier: int in range(turn - 2, 0, -1):
		await _press(_game._past_controls, "Previous")
		assert(screen.state["turn"] == earlier)
	assert(not _game._past_controls.has_node("Button_Previous"))
	await _press(_game._past_controls, "Watch fight")
	assert(_game._rewatch.fight.state["turn"] == 1)
	await _press(_game._rewatch._buttons, "Back to boards")
	await _press(_game._past_controls, "Back to shop")
	assert(_game.phase == GameController.Phase.RECRUIT)


func _after_retry(turn: int) -> void:
	_game.autoplay = true
	while _app.screen == _game:
		await get_tree().process_frame
	var result := _app.screen as Results
	result.show_board(turn - 1)
	await _press(result._buttons, "Retry turn %d" % turn)
	_game = _app.screen as Game
	_game.recruit.settle()
	await _frames(3)
	assert(_game._recording(turn).is_empty() and _game._past_boards.size() == turn - 1)
	await _click(L1Layout.rect("right.past_boards").get_center())
	assert(not _game._past_controls.has_node("Button_Next"))
	await _press(_game._past_controls, "Watch fight")
	assert(_game._rewatch.fight.state["turn"] == turn - 1)
	await _click(_app.cog.get_global_rect().get_center())
	await _press(_app.pause.get_node("Stage") as Control, "Quit to start")
	assert(not is_instance_valid(_game) and _app.pause == null and not get_tree().paused)


func _check_layout(screen: FightScreen, controls: Control) -> void:
	assert(controls.find_child("Button_Retry*", false, false) == null)
	for item: Control in controls.get_children():
		assert(controls.get_global_rect().encloses(item.get_global_rect()))
		for target: Dictionary in screen.targets_of("board"):
			var card: Control = target["node"]
			assert(not item.get_global_rect().intersects(card.get_global_rect()))


func _press(parent: Control, words: String) -> void:
	var control := parent.get_node("Button_" + words.replace(" ", "_")) as Control
	assert(control.is_visible_in_tree())
	await _click(control.get_global_rect().get_center())


func _settle(_step: String) -> void:
	_move(Vector2.ZERO)
	await _frames(4)
