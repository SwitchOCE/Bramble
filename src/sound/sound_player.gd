class_name SoundPlayer
extends Node
## The game's sound, as the autoload `Sound`. It plays the cues in assets/audio/cues.json,
## on its own bus with a limiter, at the player's volume (GameSettings).
##
## Sound must never change a fight: this reads only what the screens show, never the rules core,
## and its random source is its own. Per cue the table gives the takes, loudness, pitch range,
## gain jitter, how many may sound at once (max_voices) and the shortest gap between two starts
## (min_gap_s). A take is never the same as the one before it, nor one already used in the same
## step. A cue the table doesn't have yet stays silent and logs as dropped "missing".

const FightScore := preload("res://src/sound/fight_score.gd")
const TABLE_PATH: String = "res://assets/audio/cues.json"
const BUS: StringName = &"Sfx"
const LEFT: StringName = &"OakLeft"
const RIGHT: StringName = &"OakRight"
## The limiter is a safety net for many hits at once, not the mix.
const LIMIT_CEILING_DB: float = -1.0
const VOICES: int = 16
const MUSIC_PATH := "res://assets/audio/orchard_light.ogg"
## The voice plays at -34.6 LUFS before the shared volume, leaving room for the shop foley.
const MUSIC_DB := -5.0

## Every cue asked for, while keep_log is on: {cue, file, at_ms, gain_db, pitch, dropped}.
## dropped is "" when it played, else why not (missing, voices, gap, busy, masked).
var heard: Array[Dictionary] = []
var keep_log: bool = false
var table: Dictionary = {}

var fight_score := FightScore.new()

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _players: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
## player -> cue name it is playing
var _playing_cue: Dictionary = {}
var _streams: Dictionary = {}
var _last_take: Dictionary = {}
var _last_start_ms: Dictionary = {}
var _step_takes: Dictionary = {}
## Staggered companions belong to the screen that requested them.
var _queued: Array[Dictionary] = []


func _ready() -> void:
	# the pause panel plays a hit at the new volume while the game is paused
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	load_table(TABLE_PATH)
	_ensure_bus()
	for i: int in VOICES:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "Voice%d" % i
		player.bus = BUS
		add_child(player)
		_players.append(player)
	apply_settings()


## Orchard Light keeps its place under the combat crossfade. The audio clock owns the
## loop. Keep music out of the effect pool and on the same volume, mute and limiter as the cues.
func start_music() -> void:
	if _music != null:
		return
	var score: AudioStreamOggVorbis
	# A local install may have an older import cache. Exports use the imported stream.
	if FileAccess.file_exists(MUSIC_PATH):
		score = AudioStreamOggVorbis.load_from_file(MUSIC_PATH)
	elif ResourceLoader.exists(MUSIC_PATH):
		score = load(MUSIC_PATH) as AudioStreamOggVorbis
	if score == null:
		push_warning("sound: could not load %s" % MUSIC_PATH)
		return
	score.loop = true
	score.bpm = 80.0
	score.bar_beats = 4
	_music = AudioStreamPlayer.new()
	_music.name = "OrchardLight"
	_music.bus = BUS
	_music.stream = score
	_music.volume_db = MUSIC_DB
	add_child(_music)
	_music.play()


func stop_music() -> void:
	fight_score.stop()
	if _music != null:
		_music.stop()
		_music.queue_free()
		_music = null


func begin_fight(screen: Node, first_hit_s: float) -> void:
	fight_score.begin(_music, screen, first_hit_s)


## Reads the table; an unreadable one leaves every cue silent (and says so once).
func load_table(path: String) -> void:
	table = {}
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text) if text != "" else null
	if parsed is Dictionary:
		table = parsed
	else:
		push_warning("sound: could not read %s; no sound" % path)


## The player's volume and mute from GameSettings, applied to the sound bus.
func apply_settings() -> void:
	var bus: int = AudioServer.get_bus_index(BUS)
	if bus < 0:
		return
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(GameSettings.volume(), 0.0001)))
	AudioServer.set_bus_mute(bus, GameSettings.muted() or GameSettings.volume() <= 0.0)


## The fight screen calls this as it shows each step.
func fight_step(step: Dictionary, before: Dictionary = {}) -> void:
	_step_takes.clear()
	for cue: Dictionary in SoundCues.for_fight_step(step, table, before):
		play(str(cue["cue"]), _num(cue["delay_s"]), _num(cue["gain_db"]))


## The fight screen calls this as each moment of a fight's schedule comes (FightTimeline cues).
func fight_cue(
	cue: Dictionary, gain_db: float = 0.0, prepared: String = "", screen: Node = null
) -> void:
	_step_takes.clear()
	for each: Dictionary in SoundCues.for_fight_cue(cue, table):
		var gain := gain_db + _num(each["gain_db"])
		if each.has("surface") or prepared != "":
			# The main contact always plays immediately. Cleave companions keep their staggers.
			_start(str(each["cue"]), gain, each, prepared)
			prepared = ""
		else:
			play(str(each["cue"]), _num(each["delay_s"]), gain, screen)


## Plays a cue now, or after delay_s, with gain_db on top of the table's loudness.
func play(cue: String, delay_s: float = 0.0, gain_db: float = 0.0, screen: Node = null) -> void:
	if delay_s > 0.0:
		var at_ms: int = Time.get_ticks_msec() + int(delay_s * 1000.0)
		_queued.append({"at_ms": at_ms, "cue": cue, "gain_db": gain_db, "screen": screen})
		return
	_start(cue, gain_db)


func cancel_staggers(screen: Node) -> void:
	_queued = _queued.filter(func(item: Dictionary) -> bool: return item["screen"] != screen)


func _process(_delta: float) -> void:
	if _queued.is_empty():
		return
	var now: int = Time.get_ticks_msec()
	var pending := _queued
	_queued = []
	for item: Dictionary in pending:
		var screen: Node = item["screen"]
		if screen != null and (not screen.is_processing() or not screen.can_process()):
			continue
		if CoreUtil.to_int(item["at_ms"]) > now:
			_queued.append(item)
		else:
			_start(str(item["cue"]), _num(item["gain_db"]))


## Reserve a take only for the next actual collision. Play its friction separately so
## pausing or skipping mid-swing can never leave a future impact on the audio clock.
func approach(cue: Dictionary, seconds: float) -> String:
	var hits := SoundCues.for_fight_cue(cue, table)
	if hits.is_empty():
		return ""
	var hit := hits[0]
	var cue_name := str(hit["cue"])
	if not _is_contact(cue_name):
		return ""
	var spec := _spec(cue_name)
	var files := CoreUtil.to_array(spec.get("files", []))
	if files.is_empty():
		return ""
	var file := _choose("contact", files)
	var leads := CoreUtil.to_dict(table.get("contact_leads", {}))
	if leads.has(file):
		var player := _free_player()
		var stream := _stream(str(leads[file]))
		if player != null and stream != null:
			player.stream = stream
			player.bus = _board_bus(CoreUtil.to_int(hit.get("slot", -1)))
			player.volume_db = _num(spec["volume_db"]) + _num(hit["gain_db"])
			player.pitch_scale = clampf(stream.get_length() / seconds, 0.9, 1.6)
			player.play()
			_playing_cue[player] = "approach"
	return file


static func _is_contact(cue: String) -> bool:
	return cue in ["fight.hit.light", "fight.hit.medium", "fight.hit.heavy"]


func _spec(cue: String) -> Dictionary:
	var cues := CoreUtil.to_dict(table.get("cues", {}))
	return CoreUtil.to_dict(cues.get(cue, {}))


func _start(cue: String, gain_db: float, contact: Dictionary = {}, prepared: String = "") -> void:
	var entry: Dictionary = {"cue": cue, "file": "", "at_ms": Time.get_ticks_msec(), "dropped": ""}
	if gain_db == -INF:
		_note(entry, "masked")
		return
	var spec := _spec(cue)
	var files: Array = CoreUtil.to_array(spec.get("files", []))
	if files.is_empty():
		_note(entry, "missing")
		return
	var now: int = Time.get_ticks_msec()
	var gap_ms: int = int(_num(spec.get("min_gap_s", 0.0)) * 1000.0)
	if _last_start_ms.has(cue) and now - CoreUtil.to_int(_last_start_ms[cue]) < gap_ms:
		_note(entry, "gap")
		return
	if _voices_of(cue) >= maxi(1, CoreUtil.to_int(spec.get("max_voices", 4))):
		_note(entry, "voices")
		return
	var player: AudioStreamPlayer = _free_player()
	if player == null:
		_note(entry, "busy")
		return
	# A change of damage band must not repeat the same performance.
	var key := "contact" if _is_contact(cue) else cue
	var file := prepared if prepared != "" else _choose(key, files)
	var stream: AudioStream = _stream(file)
	if stream == null:
		_note(entry, "missing")
		return
	var pitch_range: Array = CoreUtil.to_array(spec.get("pitch", [1.0, 1.0]))
	var pitch: float = 1.0
	if pitch_range.size() == 2:
		pitch = _rng.randf_range(_num(pitch_range[0]), _num(pitch_range[1]))
	if contact.has("semitones"):
		pitch *= pow(2.0, _num(contact["semitones"]) / 12.0)
	var jitter: float = _num(spec.get("gain_jitter_db", 0.0))
	var db: float = _num(spec.get("volume_db", 0.0)) + gain_db + _rng.randf_range(-jitter, jitter)
	_last_take[key] = file
	_step_takes[file] = true
	player.stream = stream
	player.bus = _board_bus(CoreUtil.to_int(contact.get("slot", -1)))
	player.pitch_scale = pitch
	player.volume_db = db
	player.play()
	_playing_cue[player] = cue
	_last_start_ms[cue] = now
	entry["file"] = file
	entry["gain_db"] = db
	entry["pitch"] = pitch
	if contact.has("surface"):
		entry["surface"] = contact["surface"]
		entry["bus"] = player.bus
	_note(entry, "")


func _note(entry: Dictionary, dropped: String) -> void:
	entry["dropped"] = dropped
	if keep_log:
		heard.append(entry)


## A take: never the one before it, nor (while others are left) one already used in this step.
func _choose(cue: String, files: Array) -> String:
	var choices: Array[String] = []
	for value: Variant in files:
		var take: String = str(value)
		if take != str(_last_take.get(cue, "")) and not _step_takes.has(take):
			choices.append(take)
	if choices.is_empty():
		# every take used in this step: still not the one before
		for value: Variant in files:
			if str(value) != str(_last_take.get(cue, "")) or files.size() == 1:
				choices.append(str(value))
	return choices[_rng.randi_range(0, choices.size() - 1)]


func _stream(file: String) -> AudioStream:
	if not _streams.has(file):
		# Practice can reuse an older import cache. Exports only have imported resources.
		var loaded: AudioStream
		if file.ends_with(".wav") and FileAccess.file_exists(file):
			loaded = AudioStreamWAV.load_from_file(file)
		elif ResourceLoader.exists(file):
			loaded = load(file) as AudioStream
		_streams[file] = loaded
	var stream: AudioStream = _streams[file]
	return stream


func _voices_of(cue: String) -> int:
	var count: int = 0
	for player: AudioStreamPlayer in _players:
		if player.playing and str(_playing_cue.get(player, "")) == cue:
			count += 1
	return count


func _free_player() -> AudioStreamPlayer:
	for player: AudioStreamPlayer in _players:
		if not player.playing:
			return player
	return null


## Both sides read left to right. The middle back slot and all non-contact sounds stay centred.
static func _board_bus(slot: int) -> StringName:
	if slot in [0, 1, 4]:
		return LEFT
	if slot in [2, 3, 6]:
		return RIGHT
	return BUS


func _ensure_bus() -> void:
	if AudioServer.get_bus_index(BUS) >= 0:
		return
	# Godot 4.7.2's Web Audio backend inserts add_bus(-1) before Master, disconnecting
	# sample playback. Growing the bus array appends the three buses in order.
	var bus := AudioServer.bus_count
	AudioServer.bus_count += 3
	AudioServer.set_bus_name(bus, BUS)
	AudioServer.set_bus_send(bus, &"Master")
	var limiter: AudioEffectHardLimiter = AudioEffectHardLimiter.new()
	limiter.ceiling_db = LIMIT_CEILING_DB
	AudioServer.add_bus_effect(bus, limiter)
	# A small shift toward the target. Both returns pass through the same limiter and mute.
	var index := bus
	for side: StringName in [LEFT, RIGHT]:
		index += 1
		AudioServer.set_bus_name(index, side)
		AudioServer.set_bus_send(index, BUS)
		var panner := AudioEffectPanner.new()
		panner.pan = -0.14 if side == LEFT else 0.14
		AudioServer.add_bus_effect(index, panner)


static func _num(value: Variant) -> float:
	if value is float:
		return value
	if value is int:
		return float(CoreUtil.to_int(value))
	return 0.0
