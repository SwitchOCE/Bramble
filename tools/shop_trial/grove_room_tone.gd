extends Node
## Wind through two windows, a low resonance in the wood and birds outside.
## This belongs to one practice game. Its players inherit the game's pause
## and use the same Sfx bus as the shop gestures. Play.cmd --no-ambience
## leaves just the gestures and combat sounds. For a headless audio check
## pass --ambience after -- to enable the bed on the Dummy driver.

const DIRECTORY := "res://tools/shop_trial/grove_room_tone/"
const CALLS := 4
const LEVEL := 1.0 / 16.0  # Undo the recording gain in tools/sound/shop_room.py.

var _game: GameController
var _rng := RandomNumberGenerator.new()
var _layers: Array[AudioStreamPlayer] = []
var _calls: Array[AudioStreamOggVorbis] = []
var _bird: AudioStreamPlayer
var _last_call := -1
var _until_call: float
var _gain := 0.0


func _init(game: GameController) -> void:
	_game = game
	_rng.randomize()
	_until_call = _rng.randf_range(3.5, 10.0)


static func enabled() -> bool:
	var args := OS.get_cmdline_user_args()
	if args.has("--no-ambience"):
		return false
	return (
		AudioServer.get_driver_name() != "Dummy"
		or not Engine.get_write_movie_path().is_empty()
		or args.has("--ambience")
	)


## A player may quit from the pause menu. Release playbacks as it opens.
## The bird clock stays with this match, even across visits to the menu.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_silence()


func _silence() -> void:
	if _gain == 0.0:
		return
	_gain = 0.0
	for layer: AudioStreamPlayer in _layers:
		layer.stop()
	_bird.stop()


func _process(delta: float) -> void:
	if _game.autoplay or GameSettings.muted() or GameSettings.volume() <= 0.0:
		_silence()
		return
	var shop := _game.phase == GameController.Phase.RECRUIT
	if not shop and _gain == 0.0:
		return
	if _bird == null:
		_open()
	var target := move_toward(_gain, 1.0 if shop else 0.0, delta / (1.8 if shop else 0.65))
	if target == 0.0:
		_silence()
		return
	if _gain != target:
		_bird.volume_linear = target * LEVEL
		for layer: AudioStreamPlayer in _layers:
			layer.volume_linear = target * LEVEL
			if _gain == 0.0:
				layer.play(_rng.randf() * layer.stream.get_length())
		_gain = target
	if shop:
		_listen(delta)


func _voice() -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.bus = SoundPlayer.BUS
	add_child(voice)
	return voice


## Read the raw takes on first use, even if the launcher reuses an old import cache.
## The 41 and 47 second beds drift through each other. Calls run on a separate clock.
func _open() -> void:
	for take: String in ["canopy", "glass"]:
		var stream := AudioStreamOggVorbis.load_from_file(DIRECTORY + take + ".ogg")
		if stream != null:
			stream.loop = true
			var layer := _voice()
			layer.stream = stream
			_layers.append(layer)
	_bird = _voice()
	for i: int in CALLS:
		var song := AudioStreamOggVorbis.load_from_file(DIRECTORY + "call_%d.ogg" % i)
		if song != null:
			_calls.append(song)


func _listen(delta: float) -> void:
	_until_call -= delta
	if _until_call > 0.0 or _calls.is_empty():
		return
	var options := _calls.size()
	if _last_call >= 0 and options > 1:
		_last_call = (_last_call + _rng.randi_range(1, options - 1)) % options
	else:
		_last_call = _rng.randi_range(0, options - 1)
	_bird.stream = _calls[_last_call]
	_bird.pitch_scale = _rng.randf_range(0.92, 1.08)
	_bird.play()
	_until_call = _rng.randf_range(10.0, 29.0)
