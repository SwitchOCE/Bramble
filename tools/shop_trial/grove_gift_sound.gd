extends Node
## The giver taps the wood. A higher note answers from each Mouse's glass.
## The glass rings again under a blow by that heir, even when striking back.
## All starts use the fight's clock, including Watch again and speed changes.

const Flight := preload("res://tools/shop_trial/flight.gd")
const DIRECTORY := "res://tools/shop_trial/grove_gift_sound/"
## Semitones from A4 for the wood and D5 for the glass. Each new arrival on
## the same Mouse climbs one step. Its blows play those notes back down.
const WOOD: Array[int] = [0, 2, 0, 2]
const GLASS: Array[int] = [0, 2, 4, 7]
const HARMONY: Array[int] = [-5, -3, 0, 4]


class Beat:
	var gifts: Dictionary[String, Flight.Gift] = {}
	var strikes: Array[String] = []


class Heir:
	var slot: int
	var phrase: Array[int] = []
	var strikes := 0

	func receive(seat: int, key: int) -> void:
		slot = seat
		strikes = 0
		if phrase.size() == GLASS.size():
			phrase.pop_back()
		phrase.append(key)


class Note:
	var frame: int
	var part: String
	var slot: int
	var pitch: float
	var gain: float

	func _init(at: int, clip: String, seat: int, key: int, db := 0.0) -> void:
		frame = at
		part = clip
		slot = seat
		pitch = pow(2.0, key / 12.0)
		gain = db


var _screen: FightScreen
var _plan: FightTimeline
var _notes: Array[Note] = []
var _due := 0
var _last_catch := -1000
var _last_ring := -1000
var _voices: Array[AudioStreamPlayer] = []
var _clips: Dictionary[String, AudioStreamWAV] = {}


func _init(screen: FightScreen) -> void:
	name = "GiftSound"
	_screen = screen
	screen.result_shown.connect(_clear)


func _clear() -> void:
	_silence()
	_plan = null
	_notes.clear()
	_due = 0
	_last_catch = -1000
	_last_ring = -1000


func _silence() -> void:
	for voice: AudioStreamPlayer in _voices:
		voice.stop()


func _process(_delta: float) -> void:
	if not _screen.is_playing() or _screen._clock >= _screen._schedule.result_frame:
		return
	if _screen._schedule != _plan:
		_clear()
		_plan = _screen._schedule
		_arrange()
	if _notes.is_empty():
		return
	# Review has its own Pause button as well as the game's pause menu.
	var quiet := (
		GameSettings.muted()
		or GameSettings.volume() <= 0.0
		or Sound.table.is_empty()
		or not _screen.is_processing()
	)
	if quiet:
		_silence()
	while _due < _notes.size() and _notes[_due].frame <= _screen._clock:
		var note := _notes[_due]
		_due += 1
		if quiet:
			continue
		var rate := _screen.speed * _plan.speed_at(note.frame)
		# At double speed keep just the lead note and leave the blows room.
		if rate > 1.5 and note.part != "receive":
			continue
		if note.part == "receive":
			if note.frame - _last_catch < 12 * rate:
				continue
			_last_catch = note.frame
		elif note.part == "ring":
			if note.frame - _last_ring < 27 * rate:
				continue
			_last_ring = note.frame
		_play(note)


## Use the same recorded gifts as the arcs, even with guidance off. Count a
## unison (Dirge) once and play two different recipients (Widow) in harmony.
func _arrange() -> void:
	var beats: Dictionary[int, Beat] = {}
	for gift: Flight.Gift in Flight.read_gifts(_screen):
		if not beats.has(gift.land):
			beats[gift.land] = Beat.new()
		beats[gift.land].gifts[gift.heir] = gift
	if beats.is_empty():
		return
	for i: int in _plan._events.size():
		var event: Dictionary = _plan._events[i]
		if event.type != "damage" or not event.get("from_attack", false) or event.amount <= 0:
			continue
		var frame := _plan._reveal[i]
		if not beats.has(frame):
			beats[frame] = Beat.new()
		beats[frame].strikes.append("u%d" % event.source_uid)
	var heirs: Dictionary[String, Heir] = {}
	var frames := beats.keys()
	frames.sort()
	var last_gift := -1000
	for frame: int in frames:
		var beat := beats[frame]
		if not beat.gifts.is_empty():
			# Several simultaneous deaths can put a new launch right on the previous
			# catch. Give that run one departure and let a single melody carry it.
			var crowded := frame - last_gift < 32 * _plan.speed_at(frame)
			_handoff(frame, beat, heirs, crowded)
			last_gift = frame
		for key: String in beat.strikes:
			if not heirs.has(key):
				continue
			var heir := heirs[key]
			# One soft resonance per exchange, never one for each Cleave splash.
			var step := heir.phrase.size() - 1 - heir.strikes
			if step >= 0:
				_notes.append(Note.new(frame + 3, "ring", heir.slot, heir.phrase[step]))
				heir.strikes += 1
				break
	_notes.sort_custom(func(a: Note, b: Note) -> bool: return a.frame < b.frame)


func _handoff(frame: int, beat: Beat, heirs: Dictionary[String, Heir], crowded: bool) -> void:
	# When a new Mouse joins, let the one with the longer phrase keep the tune.
	var first: Flight.Gift = null
	var second: Flight.Gift = null
	for key: String in beat.gifts:
		if not heirs.has(key):
			heirs[key] = Heir.new()
		if first == null or heirs[key].phrase.size() > heirs[first.heir].phrase.size():
			second = first
			first = beat.gifts[key]
		elif second == null:
			second = beat.gifts[key]
	var step := mini(heirs[first.heir].phrase.size(), GLASS.size() - 1)
	var start := maxi(0, frame - int(Flight.TRAVEL))
	var catch_at := _catch_frame(frame)
	heirs[first.heir].receive(first.heir_slot, GLASS[step])
	if not crowded:
		_notes.append(Note.new(start, "send", first.donor_slot, WOOD[step]))
	_notes.append(Note.new(catch_at, "receive", first.heir_slot, GLASS[step]))
	if second != null:
		heirs[second.heir].receive(second.heir_slot, HARMONY[step])
		if not crowded:
			_notes.append(Note.new(catch_at, "harmony", second.heir_slot, HARMONY[step], -6.8))


## Plague can pluck just two frames before a gift lands. Give its attack room
## and let the glass answer during the same disc count. The picture never waits.
func _catch_frame(frame: int) -> int:
	for burst: Dictionary in _plan.bursts:
		var hit := CoreUtil.to_int(burst.frame)
		if absi(hit - frame) <= 3:
			return mini(hit + 7, frame + FightTimeline.COUNT - 1)
	return frame


## Three short mono takes from tools/sound/gift.py. The regular contact buses
## follow the board left to right and return through the game's Sfx limiter.
func _play(note: Note) -> void:
	var clip := "receive" if note.part == "harmony" else note.part
	if not _clips.has(clip):
		var wav := AudioStreamWAV.load_from_file(DIRECTORY + clip + ".wav")
		if wav == null:
			return
		_clips[clip] = wav
	var voice: AudioStreamPlayer
	if _voices.size() < 4:
		voice = AudioStreamPlayer.new()
		add_child(voice)
	else:
		voice = _voices.pop_front()
	_voices.append(voice)
	voice.stream = _clips[clip]
	voice.bus = SoundPlayer._board_bus(note.slot)
	voice.pitch_scale = note.pitch
	voice.volume_db = note.gain
	voice.play()
