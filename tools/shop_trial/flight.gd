extends Node
## A Hand-me-down follows the played log, including repeated gifts and moving recipients.
## Draw after FightScreen poses the cards. Use its clock for the whole effect, even on pause.

const LEAD := Color("442414")
const HONEY := Color("ffb738")
const CORE := Color("fff4b8")
const TRAVEL := 18.0
const TAIL := 12.0
const CATCH := 12.0


class Gift:
	var source: String
	var slot: Vector2
	var heir: String
	var land: int
	var pill: String
	var repeat := 0


var enabled := true:
	set(value):
		enabled = value
		set_process(enabled)
		if _fight != null:
			_sync()

var _fight: FightScreen
var _plan: FightTimeline
var _glass := Node2D.new()
var _gifts: Array[Gift] = []
var _active: Array[Gift] = []


func setup(controller: GameController) -> void:
	_fight = controller.fight
	_glass.name = "HandMeDown"
	# Draw after the disc at its depth, below the running total.
	_glass.z_index = FightGains.DISC_Z
	_glass.hide()
	_glass.draw.connect(_draw_gifts)
	_fight._stage.add_child(_glass)
	_fight.result_shown.connect(_clear)


func _clear() -> void:
	_glass.hide()
	_gifts.clear()
	_active.clear()
	_plan = null


func _process(_delta: float) -> void:
	_sync()


func _sync() -> void:
	if not _fight.is_playing() or _fight._clock >= _fight._schedule.result_frame:
		return
	if _plan != _fight._schedule:
		_clear()
		_plan = _fight._schedule
		_read_gifts()
	_active.clear()
	for gift: Gift in _gifts:
		var age := _fight._clock - gift.land
		if age < -TRAVEL or age >= CATCH:
			continue
		# Replace only this travelling +N. FightGains keeps its tally, flare and disc count.
		var held: Dictionary = _fight._gains._tags.get(gift.pill, {})
		if not held.is_empty():
			var pill: Control = held["node"]
			pill.visible = not enabled
		if enabled:
			_active.append(gift)
	_glass.visible = not _active.is_empty()
	if _glass.visible:
		_glass.queue_redraw()


func _read_gifts() -> void:
	# Match each buff to its own scheduled gain by both UIDs and its resulting Attack.
	# Another simultaneous death can be the timeline's generic "cause" of a stat gain.
	var gains := {}
	for j: int in _plan.gains.size():
		var gain: Dictionary = _plan.gains[j]
		var stats: Dictionary = gain["stats"]
		if stats.has("attack"):
			var attack: Array = stats["attack"]
			gains[[gain["source"], gain["uid"], attack[1]]] = j
	var giver: Dictionary = {}
	var copies := {}
	for i: int in _plan._events.size():
		var event: Dictionary = _plan._events[i]
		match event["type"]:
			"attack", "death", "pass":
				giver = {}
			"trigger":
				# Old Mother can spend a charge between the trigger and its gifts.
				if event["mechanic"] == "mouse_hand_me_down":
					giver = event
				elif event["mechanic"] != "mouse_old_mother":
					giver = {}
			"buff":
				if giver.is_empty() or event.get("source_uid") != giver["uid"]:
					continue
				var gift := Gift.new()
				gift.source = "u%d" % giver["uid"]
				gift.slot = _fight.unit_xy(
					CoreUtil.to_int(giver["side"]), CoreUtil.to_int(giver["slot"])
				)
				gift.heir = "u%d" % event["uid"]
				# A charge can put the buff in a non-gain beat. It still has a reveal frame.
				gift.land = _plan._reveal[i]
				var index: int = gains.get([gift.source, event["uid"], event["attack"]], -1)
				if index >= 0:
					gift.land = _plan.gains[index]["land"]
					gift.pill = "f%d_attack" % index
				var pair := [gift.source, gift.heir, gift.land]
				gift.repeat = copies.get(pair, 0)
				copies[pair] = gift.repeat + 1
				_gifts.append(gift)


func _draw_gifts() -> void:
	for gift: Gift in _active:
		var heir := _fight._kept_node(gift.heir) as GlassCard
		if heir == null:
			continue
		var giver := _fight._kept_node(gift.source) as GlassCard
		var start := gift.slot + FightGains._disc_local(heir, "attack")
		if giver != null:
			start = FightGains._disc_xy(giver, "attack")
		var end := FightGains._disc_xy(heir, "attack")
		var radius := FightGains._disc_r(heir, "attack") * heir.scale.y
		var age := _fight._clock - gift.land
		var disc := _plan.disc_at(gift.heir, "attack", _fight._clock)
		var rim := radius * GlassPieces.as_float(disc.get("scale", 1.0)) + 5.0
		# Between rows, come around the Attack side so the bead clears the heir's face.
		# Within a row, arch above the numbers. Paired gifts take separate arcs.
		var gap := (end - start).abs()
		var bend := Vector2.LEFT if gap.y > gap.x else Vector2.UP
		var lift := clampf(start.distance_to(end) * 0.29, 36.0, 72.0) + gift.repeat * 25.0
		var middle := start.lerp(end, 0.5) + bend * lift * 2.0
		var approach := end.direction_to(middle)
		if age < TAIL:
			_trail(start, middle, end + approach * rim, age)
		if age >= 0.0 and gift.repeat == 0:
			_catch(end, rim, approach.angle(), age / CATCH)


func _trail(start: Vector2, middle: Vector2, end: Vector2, age: float) -> void:
	var points := PackedVector2Array()
	var glow := PackedColorArray()
	var lead := PackedColorArray()
	var light := PackedColorArray()
	var core := PackedColorArray()
	var fade := 1.0 - maxf(age, 0.0) / TAIL
	for i: int in 17:
		var t := i / 16.0
		var frame := lerpf(maxf(-TRAVEL, age - TAIL), minf(age, 0.0), t)
		var along := RecruitTurnStart._arrive(1.0 + frame / TRAVEL)
		points.append(start.lerp(middle, along).lerp(middle.lerp(end, along), along))
		var alpha := fade * smoothstep(0.0, 0.54, t)
		glow.append(Color(HONEY, 0.28 * alpha))
		lead.append(Color(LEAD, alpha))
		light.append(Color(HONEY, alpha))
		core.append(Color(CORE, alpha * t))
	if age > -TRAVEL:
		_glass.draw_polyline_colors(points, glow, 23.0, true)
		_glass.draw_polyline_colors(points, lead, 11.0, true)
		_glass.draw_polyline_colors(points, light, 7.0, true)
		_glass.draw_polyline_colors(points, core, 2.5, true)
	if age < 0.0:
		var size := lerpf(0.48, 1.0, smoothstep(-TRAVEL, -TRAVEL + 4.0, age))
		_bead(points[-1], points[-2].direction_to(points[-1]).angle(), size)
		if age > -TRAVEL + 6.0:
			_bead(points[8], points[7].direction_to(points[8]).angle(), 0.42)


func _bead(at: Vector2, angle: float, size: float) -> void:
	_glass.draw_set_transform(at, angle, Vector2.ONE * size)
	_glass.draw_circle(Vector2.ZERO, 22.0, Color(HONEY, 0.22))
	_glass.draw_circle(Vector2.ZERO, 16.0, Color(HONEY, 0.40))
	var cut := PackedVector2Array(
		[Vector2(18, 0), Vector2(0, -12), Vector2(-18, 0), Vector2(0, 12)]
	)
	_glass.draw_colored_polygon(cut, LEAD)
	_glass.draw_colored_polygon(Transform2D.IDENTITY.scaled(Vector2.ONE * 0.80) * cut, HONEY)
	_glass.draw_colored_polygon(Transform2D.IDENTITY.scaled(Vector2.ONE * 0.53) * cut, CORE)
	_glass.draw_set_transform(Vector2.ZERO)


func _catch(at: Vector2, radius: float, angle: float, t: float) -> void:
	# Two lit edges wrap around the swelling Attack disc, leaving its number clear.
	var sweep := 1.0 - (1.0 - t) * (1.0 - t)
	for side: float in [-1.0, 1.0]:
		var first := angle + side * t * t * PI
		var last := angle + side * (0.34 + sweep * (PI - 0.34))
		_glass.draw_arc(at, radius, first, last, 20, Color(LEAD, 1.0 - t), 11, true)
		_glass.draw_arc(at, radius, first, last, 20, Color(HONEY, 1.0 - t), 7, true)
		_glass.draw_arc(at, radius, first, last, 20, Color(CORE, 1.0 - t), 3, true)
		_bead(at + Vector2.from_angle(last) * radius, last + PI / 2, 0.78 * (1.0 - t))
