extends Node
## Original mono wood, paper, coin and glass sounds for the desktop shop.
## The game's Sfx bus owns volume, mute and the limiter. Keep the sounds and
## voices local to this match so they leave with it, including on Retry.

const DIRECTORY := "res://tools/shop_trial/grove_shop_sound/"
const ACCENTS := ["upgrade", "triple", "keepsake"]
const VOICES := 3

var _voices: Array[AudioStreamPlayer] = []
var _clips: Dictionary[String, AudioStreamWAV] = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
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
	for voice: AudioStreamPlayer in _voices:
		if voice.playing:
			continue
		# Read raw PCM once per sound. The trial launcher can reuse an older import cache.
		if not _clips.has(cue):
			_clips[cue] = AudioStreamWAV.load_from_file(DIRECTORY + cue + ".wav")
		if _clips[cue] == null:
			return
		voice.stream = _clips[cue]
		voice.pitch_scale = 1.0 if cue in ACCENTS else _rng.randf_range(0.97, 1.03)
		voice.play()
		return


## One sound per gesture. A merge replaces the purchase, even on a direct drop.
static func _cue(action: Dictionary, events: Array) -> String:
	for event: Dictionary in events:
		if event.get("type") == "triple":
			return "triple"
	match action.get("type"):
		"buy":
			return "board" if CoreUtil.to_int(action.get("slot", -1)) >= 0 else "buy"
		"play":
			return "place" if CoreUtil.to_int(action.get("slot", -1)) >= 0 else "move"
		"move", "to_hand", "pick":
			return "move"
		"sell", "refresh", "upgrade", "keepsake":
			return str(action["type"])
	return ""
