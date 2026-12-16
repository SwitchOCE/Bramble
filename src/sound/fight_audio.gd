extends RefCounted
## Per-replay cursors. A prepared take belongs only to the next cue on this screen.

var _screen: Node
var _schedule: FightTimeline
var _cue_due := 0
var _lift_due := 0
var _prepared_take := ""


func begin(screen: Node, plan: FightTimeline, speed: float) -> void:
	_screen = screen
	Sound.cancel_staggers(screen)
	_schedule = plan
	_cue_due = 0
	_lift_due = 0
	_prepared_take = ""
	for attack: Dictionary in plan.attacks:
		var contact := CoreUtil.to_int(attack["contact"])
		if contact >= 0:
			Sound.begin_fight(screen, contact / (60.0 * maxf(speed, 0.01)))
			break


func skip(clock: float) -> void:
	Sound.cancel_staggers(_screen)
	_lift_due = _schedule.attacks.size()
	_prepared_take = ""
	while (
		_cue_due < _schedule.cues.size()
		and CoreUtil.to_int(_schedule.cues[_cue_due]["frame"]) < clock
	):
		_cue_due += 1


func advance(clock: float, speed: float, moving: bool) -> void:
	var cues: Array[Dictionary] = _schedule.cues
	while _cue_due < cues.size() and CoreUtil.to_int(cues[_cue_due]["frame"]) <= clock:
		Sound.fight_cue(
			cues[_cue_due], SoundCues.accent_gain(cues, _cue_due, speed), _prepared_take, _screen
		)
		_prepared_take = ""
		_cue_due += 1
	# Look ahead only through clear air. A crowded trigger or fast replay can omit
	# part of the approach. The strike is always fired by its own contact frame.
	if moving and _prepared_take == "" and _cue_due < cues.size():
		var next := cues[_cue_due]
		if next.get("contact", false):
			var left := (
				(CoreUtil.to_int(next["frame"]) - clock)
				/ (60.0 * speed * _schedule.speed_at(clock))
			)
			if left >= 0.09 and left <= 0.16:
				_prepared_take = Sound.approach(next, left)
	while _lift_due < _schedule.attacks.size():
		var attack: Dictionary = _schedule.attacks[_lift_due]
		if CoreUtil.to_int(attack["lift"]) > clock:
			break
		_lift_due += 1
		if moving and SoundCues.audible_lift(attack, _schedule, _cue_due, clock, speed):
			Sound.play("fight.lift")
