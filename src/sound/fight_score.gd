extends RefCounted
## The shop clock continues under the fight. Fade it back in at the result, even on Skip.
## These two loop points are on bar lines. Their pulse is a dotted quarter and a quarter.
const TRACKS := [
	"res://assets/audio/hedge_run.ogg",
	"res://assets/audio/bracken_march.ogg",
]
const VOLUME_DB := -7.0
const FADE := 0.36

var voice: AudioStreamPlayer
var _owner := 0
var _next := 0
var _fade: Tween
var _orchard: AudioStreamPlayer
var _shop_gain: float
var _outgoing: Array[AudioStreamPlayer] = []


func begin(shop: AudioStreamPlayer, owner: Node, first_hit_s: float) -> void:
	if shop == null or first_hit_s < 0.0:
		return
	var path: String = TRACKS[_next]
	var stream: AudioStreamOggVorbis
	if FileAccess.file_exists(path):
		stream = AudioStreamOggVorbis.load_from_file(path)
	elif ResourceLoader.exists(path):
		stream = load(path) as AudioStreamOggVorbis
	if stream == null:
		push_warning("sound: could not load %s" % path)
		return
	stream.loop = true
	stream.bpm = 90.0 if _next == 0 else 108.0
	stream.bar_beats = 2 if _next == 0 else 4
	_next = (_next + 1) % TRACKS.size()
	_owner = owner.get_instance_id()
	if _orchard == null:
		_orchard = shop
		_shop_gain = shop.volume_linear
	# Watch again may interrupt the result fade while the shop is still inaudible.
	if voice != null:
		_outgoing.append(voice)
		var tail := voice.create_tween()
		tail.tween_property(voice, "volume_linear", 0.0, FADE)
		tail.tween_callback(_retire.bind(voice))
	voice = AudioStreamPlayer.new()
	voice.name = "FightMusic"
	voice.bus = shop.bus
	voice.stream = stream
	voice.volume_linear = 0.0
	shop.get_parent().add_child(voice)
	# Cue into the opening bar so the first collision lands on a pulse. The cards keep
	# their own clock through triggers, speed changes and the end-of-fight acceleration.
	voice.play(fposmod(-first_hit_s, 60.0 / stream.bpm))
	_crossfade(0.0, db_to_linear(VOLUME_DB))


func finish(owner: Node) -> void:
	if owner.get_instance_id() != _owner:
		return
	_owner = 0
	_crossfade(_shop_gain, 0.0)
	_fade.chain().tween_callback(stop)


func _crossfade(shop_gain: float, fight_gain: float) -> void:
	if _fade != null:
		_fade.kill()
	_fade = _orchard.create_tween().set_parallel()
	_fade.tween_property(_orchard, "volume_linear", shop_gain, FADE)
	_fade.tween_property(voice, "volume_linear", fight_gain, FADE)


func _retire(old: AudioStreamPlayer) -> void:
	_outgoing.erase(old)
	old.stop()
	old.queue_free()


func stop() -> void:
	_owner = 0
	if _fade != null:
		_fade.kill()
		_fade = null
	for old: AudioStreamPlayer in _outgoing:
		old.stop()
		old.queue_free()
	_outgoing.clear()
	if voice != null:
		voice.stop()
		voice.queue_free()
		voice = null
	if _orchard != null:
		_orchard.volume_linear = _shop_gain
		_orchard = null
