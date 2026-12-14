extends "res://tools/shop_trial/grove_result_check.gd"
## Real menu buttons and complete matches. Run headless at --fixed-fps 15.

var _landed := false


func _run() -> void:
	_mix(false, 0.4)
	add_child(_app)
	_app._menu_sound.finished.connect(func() -> void: _landed = true)
	var menu := _app.screen as App.Menu
	var motion := InputEventMouseMotion.new()
	var play := menu._stage.get_node("Button_Play") as Button
	motion.position = play.get_global_rect().get_center()
	get_viewport().push_input(motion, true)
	await get_tree().process_frame
	_expect("")
	var before := Sound._rng.state
	await _press(menu._stage, "Play", "deal")
	var game := await _opened()
	var result := await _finish(game)
	_expect("")
	var turn := CoreUtil.to_int(result.boards[result.featured]["turn"])
	await _press(result._stage, "Retry turn %d" % turn, "retry")
	game = _app.screen as Game
	assert(ViewAdapter.recruit_state(game.flow) == _shops[turn])
	result = await _finish(game)
	await _press(result._stage, "Play again", "deal")
	game = await _opened()
	assert(game.flow.session.round_number == 1 and Sound._rng.state == before)

	# No cue on opening the menu or starting a game without a button.
	_app.show_start()
	await _app._choose(Trial.SHIFT, 1)
	_expect("")
	result = await _finish(_app.screen as Game)
	_mix(true, 0.4)
	result.show_board(result.boards.size() - 1)
	await _press(result._buttons, "Retry turn %d" % result.round_number, "")
	result = await _finish(_app.screen as Game)
	_mix(false, 0.0)
	await _press(result._stage, "Play again", "")
	await _opened()
	print("PASS: Play, Retry, Play again, hover, automatic start, autoplay, Sfx and mute.")
	get_tree().quit()


func _opened() -> Game:
	while not _app.screen is Game:
		await get_tree().process_frame
	return _app.screen as Game


func _press(stage: Control, words: String, cue: String) -> void:
	await _click(stage, words)
	# Reading content or restoring a late turn can outlast the entire sample.
	await get_tree().process_frame
	_expect(cue)


func _expect(cue: String) -> void:
	var voice := _app._menu_sound
	assert(voice.bus == SoundPlayer.BUS)
	if cue.is_empty():
		assert(voice.stream == null and not voice.playing and not _landed)
		return
	var wav := voice.stream as AudioStreamWAV
	assert((voice.playing or _landed) and wav != null and wav.resource_name == cue)
	assert(not wav.stereo and wav.mix_rate == 48000 and wav.get_length() < 0.7)
	voice.stop()
	voice.stream = null
	_landed = false


static func _mix(muted: bool, volume: float) -> void:
	GameSettings.set_muted(muted, false)
	GameSettings.set_volume(volume, false)
	Sound.apply_settings()
	var bus := AudioServer.get_bus_index(SoundPlayer.BUS)
	assert(AudioServer.is_bus_mute(bus) == (muted or volume == 0.0))
	if volume > 0.0:
		assert(is_equal_approx(AudioServer.get_bus_volume_db(bus), linear_to_db(volume)))
