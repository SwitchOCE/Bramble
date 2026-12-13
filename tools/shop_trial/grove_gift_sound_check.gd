extends "res://tools/shop_trial/flight_check.gd"
## Headless at --fixed-fps 60. Real fights and player starts, including a
## Plague and a pair of doubled handoffs on the same death.

const Table := preload("res://tools/shop_trial/grove_fight_table.gd")
const GiftSound := preload("res://tools/shop_trial/grove_gift_sound.gd")

var _sound: GiftSound


func _run() -> void:
	Sound.table = {"cues": {}}  # Leave the global player idle during this fixed-fps check.
	_mix(false, 0.7)
	var game := GameController.new()
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(game)
	game.fight = _screen
	game.add_child(_screen)
	Table.new().install(_screen)
	game.add_child(_flight)
	_flight.setup(game)
	_sound = _screen.get_node("GiftSound") as GiftSound
	_play({0: "cousin"})
	await _through(1)
	assert(_sound._notes.is_empty() and _sound._voices.is_empty())
	_screen.skip()
	await _directions()
	await _crowded()
	await _flurry()
	var held: WeakRef = weakref(_sound)
	game.queue_free()
	await get_tree().process_frame
	assert(held.get_ref() == null)
	OS.delay_msec(100)  # Let the audio thread release its last mix.
	print("PASS gift sound: direction, pause, skip, mute, replay, Plague, Dirge, Widow, speed")
	get_tree().quit()


func _directions() -> void:
	_flight.enabled = false
	_play({0: "cousin", 3: "hedgerow-scout"}, 1)
	var replay := _screen._replay
	var gift := Flight.read_gifts(_screen)[0]
	var start := gift.land - int(Flight.TRAVEL)
	await _through(start - 1)
	assert(_sound._voices.is_empty())
	await _through(start)
	assert(_sound._voices.size() == 1)
	_check_voice("send", SoundPlayer.LEFT)
	get_tree().paused = true
	await get_tree().process_frame
	await get_tree().process_frame
	assert(_screen._clock == start and _sound._due == 1)
	get_tree().paused = false
	_screen.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	assert(_screen._clock == start and _sound._due == 1 and _silent())
	_screen.set_process(true)
	await _through(gift.land)
	_check_voice("receive", SoundPlayer.RIGHT)
	_screen.skip()
	assert(_silent() and _sound._notes.is_empty())
	for muted: bool in [true, false]:
		_mix(muted, 0.7 if muted else 0.0)
		_screen.play(replay)
		await _through(gift.land)
		assert(_sound._due == 2 and _silent())
		_mix(false, 0.7)
		await _through(gift.land + 2)
		assert(_silent())
		_screen.skip()
	_screen.play(replay)
	await _through(start)
	_check_voice("send", SoundPlayer.LEFT)
	_screen.skip()
	assert(_silent() and _sound._due == 0)


static func _swarm(mirror: bool) -> FightReplay:
	var game := CoreKit.content(["mouse", "locust"], false).session(1)
	game.start_round()
	var board := [
		"cousin",
		"cousin",
		"hedgerow-scout",
		"hedgerow-scout",
		"widow-thimble",
		"the-eighth-plague",
		"dirge-singer"
	]
	for slot: int in board.size():
		CoreKit.put(game, game.player(0), str(board[slot]), slot)
	if mirror:
		var foes := [
			"cousin", "cousin", "cousin", "cousin", "widow-thimble", "needle-sister", "dirge-singer"
		]
		for slot: int in foes.size():
			CoreKit.put(game, game.player(1), str(foes[slot]), slot)
	else:
		Kit.wall(game, game.player(1), 0, 50, 500)
	var battle := Kit.fight(game)
	return FightReplay.build({"you_side": 0}, battle.events, {})


func _crowded() -> void:
	var replay := _swarm(false)
	_screen.play(replay)
	var plan := replay.plan
	var before := [plan._events, plan._reveal, plan.cues, plan.gains, plan.result_frame]
	before = before.duplicate(true)
	await _through(1)
	var gifts := Flight.read_gifts(_screen)
	var land := gifts[0].land
	assert(gifts[3].land == land and gifts[3].repeat == 1)
	var notes := _sound._notes
	assert(notes[0].part == "send" and notes[1].frame == notes[2].frame)
	assert(notes[1].frame > land and notes[1].frame < land + FightTimeline.COUNT)
	assert(notes[3].frame > land + FightTimeline.COUNT)
	var catches: Array[float] = []
	var rings := 0
	for note: GiftSound.Note in notes:
		if note.part == "receive":
			catches.append(note.pitch)
		if note.part == "ring":
			rings += 1
	assert(catches.size() == 4 and catches[1] > catches[0] and rings == 3)
	await _through(notes[1].frame)
	assert(_sound._due == 3)
	await _through(plan.result_frame)
	assert(_sound._clips.has("ring") and _silent())
	_screen.speed = 2.0
	_screen.play(replay)
	await _through(land - 1)
	assert(_silent())
	await _through(land + FightTimeline.COUNT)
	_check_voice("receive", SoundPlayer.LEFT)
	assert(_sound._voices.filter(func(v: AudioStreamPlayer) -> bool: return v.playing).size() == 1)
	_screen.skip()
	assert(before == [plan._events, plan._reveal, plan.cues, plan.gains, plan.result_frame])


## Both sides pass Attack. A run of overlapping arcs has one send and
## one melody. At 2x even its closest landings share a single note.
func _flurry() -> void:
	var replay := _swarm(true)
	for rate: float in [1.0, 2.0]:
		_screen.speed = rate
		_screen.play(replay)
		await _through(1)
		var sends := 0
		var leads := 0
		for note: GiftSound.Note in _sound._notes:
			if note.part == "send":
				sends += 1
			if note.part == "receive":
				leads += 1
		var last := -1000
		var heard := 0
		while _screen._clock < replay.plan.result_frame:
			if _sound._last_catch > last:
				var frame := _sound._last_catch
				assert(frame - last >= 12 * rate * replay.plan.speed_at(frame))
				last = frame
				heard += 1
			await get_tree().process_frame
		assert(0 < sends and sends < leads and 0 < heard and heard < leads)


func _check_voice(clip: String, bus: StringName) -> void:
	var voice: AudioStreamPlayer = _sound._voices.back()
	var wav := _sound._clips[clip]
	assert(voice.playing and voice.stream == wav and voice.bus == bus)
	assert(wav.mix_rate == 48000 and wav.format == AudioStreamWAV.FORMAT_16_BITS and not wav.stereo)


func _silent() -> bool:
	return _sound._voices.all(func(v: AudioStreamPlayer) -> bool: return not v.playing)


func _through(frame: int) -> void:
	while _screen._clock < frame:
		await get_tree().process_frame


static func _mix(muted: bool, volume: float) -> void:
	GameSettings.set_muted(muted, false)
	GameSettings.set_volume(volume, false)
	Sound.apply_settings()
