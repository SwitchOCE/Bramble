extends Node
## Original mono shop foley. Render the bank with tools/sound/shop_foley.py.
## The game's Sfx bus owns volume, mute and the limiter. Keep the sounds and
## voices local to this match so they leave with it, including on Retry.

const DIRECTORY := "res://src/table/grove_shop_sound/"
const TAKES := {"buy": 3, "board": 3, "place": 4, "move": 4, "sell": 3, "refresh": 3}
const ACCENTS := ["upgrade", "triple", "keepsake"]
const VOICES := 3

var _voices: Array[AudioStreamPlayer] = []
var _clips: Dictionary[String, AudioStreamWAV] = {}
var _last: Dictionary[String, int] = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for i: int in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = SoundPlayer.BUS
		add_child(voice)
		_voices.append(voice)


func accepted(action: Dictionary, events: Array) -> void:
	if GameSettings.muted() or GameSettings.volume() <= 0.0:
		return
	var cue := _cue(action, events)
	if cue.is_empty():
		return
	var take := _take(cue)
	# Read raw PCM once per take. The trial launcher can reuse an older import cache.
	if not _clips.has(take):
		var wav := AudioStreamWAV.load_from_file(DIRECTORY + take + ".wav")
		if wav == null:
			return
		wav.resource_name = cue
		_clips[take] = wav
	var voice := _voice()
	_voices.erase(voice)
	_voices.append(voice)
	voice.stream = _clips[take]
	voice.play()


## The sound of a repeated move varies independently of the game's random draws.
func _take(cue: String) -> String:
	if not TAKES.has(cue):
		return cue
	var count: int = TAKES[cue]
	var last: int = _last.get(cue, 0)
	var index := _rng.randi_range(1, count if last == 0 else count - 1)
	if last > 0 and index >= last:
		index += 1
	_last[cue] = index
	return cue if index == 1 else "%s_%d" % [cue, index]


## Give a rapid gesture the oldest ordinary voice before cutting a reward short.
func _voice() -> AudioStreamPlayer:
	for voice: AudioStreamPlayer in _voices:
		if not voice.playing:
			return voice
	for voice: AudioStreamPlayer in _voices:
		if voice.stream.resource_name not in ACCENTS:
			return voice
	return _voices.front()


## One sound per gesture. A merge replaces the purchase, even on a direct drop.
static func _cue(action: Dictionary, events: Array) -> String:
	for event: Dictionary in events:
		if event.get("type") == "triple":
			return "triple"
		if event.get("type") == "freeze":
			return "freeze" if event["frozen"] else "thaw"
	match action.get("type"):
		"buy":
			return "board" if CoreUtil.to_int(action.get("slot", -1)) >= 0 else "buy"
		"play":
			return "place" if CoreUtil.to_int(action.get("slot", -1)) >= 0 else "move"
		"move", "to_hand", "pick", "swap_hand":
			return "move"
		"sell", "refresh", "upgrade", "keepsake":
			return str(action["type"])
	return ""
