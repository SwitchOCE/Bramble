extends Node
## A Hand-me-down follows the played log, including repeated gifts and moving recipients.
## Draw after FightScreen poses the cards. Use its clock for the whole effect, even on pause.

const LEAD := Color("291911")
const AMBER := Color("dd701a")
const HONEY := Color("ffb738")
const CORE := Color("fff4b8")
const TRAVEL := 18.0
const TAIL := FightTimeline.COUNT * 2.0
const CATCH := FightTimeline.TAG_HOLD


class Gift:
	var source: String
	var slot: Vector2
	var donor_slot: int
	var heir: String
	var heir_slot: int
	var attack: int
	var land: int
	var pill: String
	var flare: String
	var repeat := 0
	var bow: Vector2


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
		_gifts = read_gifts(_fight)
	_active.clear()
	for gift: Gift in _gifts:
		var age := _fight._clock - gift.land
		if age < -TRAVEL or age >= CATCH:
			continue
		if not gift.pill.is_empty():
			_dress_gain(gift, age)
		if enabled:
			_active.append(gift)
	_glass.visible = not _active.is_empty()
	if _glass.visible:
		_glass.queue_redraw()


## Replace the travelling +N and its flare, keeping the tally and the actual disc count.
## Only the digits swell in GlassCard. Keep them inside the setting and let the rim pulse.
func _dress_gain(gift: Gift, age: float) -> void:
	var held: Dictionary = _fight._gains._tags.get(gift.pill, {})
	if not held.is_empty():
		var pill: Control = held["node"]
		pill.visible = not enabled
	if age < 0.0 or age >= FightTimeline.SWELL_BACK:
		return
	var ring: Node2D = _fight._gains._rings.get(gift.flare)
	if ring != null:
		ring.visible = not enabled
	var over: FightGainDisc = _fight._gains._discs.get(gift.heir)
	if over == null or not over.visible:
		return
	# A later gain can already be counting here. Touch only this gift's presentation.
	var shown: Dictionary = over.discs.get("attack", {})
	if shown.get("to") != gift.attack:
		return
	var disc := _plan.disc_at(gift.heir, "attack", _fight._clock)
	var pop := GlassPieces.as_float(disc["scale"])
	shown["scale"] = lerpf(1.0, pop, 0.14) if enabled else pop
	over.queue_redraw()


## The picture and the sound follow the same log, even with guidance switched off.
static func read_gifts(fight: FightScreen) -> Array[Gift]:
	var plan := fight._schedule
	var gifts: Array[Gift] = []
	# Match each buff to its own scheduled gain by both UIDs and its resulting Attack.
	# Another simultaneous death can be the timeline's generic "cause" of a stat gain.
	var gains := {}
	for j: int in plan.gains.size():
		var gain: Dictionary = plan.gains[j]
		var stats: Dictionary = gain["stats"]
		if stats.has("attack"):
			var attack: Array = stats["attack"]
			gains[[gain["source"], gain["uid"], attack[1]]] = j
	var giver: Dictionary = {}
	var copies := {}
	for i: int in plan._events.size():
		var event: Dictionary = plan._events[i]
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
				gift.donor_slot = CoreUtil.to_int(giver["slot"])
				gift.slot = fight.unit_xy(CoreUtil.to_int(giver["side"]), gift.donor_slot)
				gift.heir = "u%d" % event["uid"]
				gift.heir_slot = CoreUtil.to_int(event["slot"])
				gift.attack = CoreUtil.to_int(event["attack"])
				# A charge can put the buff in a non-gain beat. It still has a reveal frame.
				gift.land = plan._reveal[i]
				var index: int = gains.get([gift.source, event["uid"], event["attack"]], -1)
				if index >= 0:
					gift.land = plan.gains[index]["land"]
					gift.pill = "f%d_attack" % index
					gift.flare = "r%d_attack" % index
				var pair := [gift.source, gift.heir, gift.land]
				gift.repeat = copies.get(pair, 0)
				copies[pair] = gift.repeat + 1
				# Pick the bend at rest. A lunge can otherwise flip the arc in mid-air.
				var gap := fight.unit_xy(CoreUtil.to_int(giver["side"]), gift.heir_slot) - gift.slot
				var bend := Vector2.LEFT if absf(gap.y) > absf(gap.x) else Vector2.UP
				var lift := clampf(gap.length() * 0.29, 36.0, 72.0) + gift.repeat * 25.0
				gift.bow = bend * lift * 2.0
				gifts.append(gift)
	return gifts


func _draw_gifts() -> void:
	var forks: Dictionary[Vector2, float] = {}
	var marked := {}
	# Draw only one rim per heir, even when the Dirge-singer doubles the whole fork.
	for i: int in range(_active.size() - 1, -1, -1):
		var gift := _active[i]
		var heir := _fight._kept_node(gift.heir) as GlassCard
		if heir == null:
			continue
		var giver := _fight._kept_node(gift.source) as GlassCard
		var start := _fork_origin(gift, heir)
		if giver != null:
			start = FightGains._disc_xy(giver, "attack")
		var end := FightGains._disc_xy(heir, "attack")
		var radius := FightGains._disc_r(heir, "attack") * heir.scale.y
		var age := _fight._clock - gift.land
		var pulse := sin(PI * clampf(age / FightTimeline.COUNT, 0.0, 1.0))
		var rim := radius + 6.0 + 4.0 * pulse
		var middle := start.lerp(end, 0.5) + gift.bow
		var approach := end.direction_to(middle)
		if age < TAIL:
			var fade := 1.0 - smoothstep(0.0, TAIL, age)
			if giver == null:
				if not forks.has(start) or fade > forks[start]:
					forks[start] = fade
			else:
				# The War-drummer can trigger a living donor. Leave its number legible.
				start += start.direction_to(middle) * (FightGains._disc_r(giver, "attack") + 6.0)
			_trail(start, middle, end + approach * rim, age, fade)
		if age >= 0.0 and gift.repeat == 0 and not marked.has(gift.heir):
			_catch(end, rim, approach.angle(), heir.rotation, age, pulse)
			marked[gift.heir] = true
	for at: Vector2 in forks:
		_bead(at, -PI / 2.0, 0.60, forks[at])


## A new life can drop into the donor's slot while the fork is still lit. Let its
## Attack disc push the join just below the setting as it settles into place.
func _fork_origin(gift: Gift, heir: GlassCard) -> Vector2:
	var at := gift.slot + FightGains._disc_local(heir, "attack")
	var key: Variant = _fight._rest_at.find_key(gift.slot)
	if key != null and key != gift.source:
		var incoming := _fight._kept_node(str(key)) as GlassCard
		if incoming != null:
			var centre := FightGains._disc_xy(incoming, "attack")
			var clearance := FightGains._disc_r(incoming, "attack") * incoming.scale.y + 15.0
			at.y += clampf(centre.y + clearance - at.y, 0.0, clearance)
	return at


## Keep the fork joined through the count. With FAST, a travelling bead alone can be
## on screen for just six frames at 30 fps. The brightest part leads the eye outwards.
func _trail(start: Vector2, middle: Vector2, end: Vector2, age: float, fade: float) -> void:
	var t := clampf(1.0 + age / TRAVEL, 0.0, 1.0)
	var head := lerpf(t, RecruitTurnStart._arrive(t), 0.4)
	var points := PackedVector2Array()
	var light := PackedColorArray()
	var core := PackedColorArray()
	for i: int in 17:
		var f := i / 16.0
		var u := f * head
		points.append(start.lerp(middle, u).lerp(middle.lerp(end, u), u))
		light.append(Color(AMBER.lerp(HONEY, f), fade))
		core.append(Color(CORE, fade * lerpf(0.34, 1.0, f)))
	if head > 0.0:
		_glass.draw_polyline(points, Color(HONEY, 0.23 * fade), 20.0, true)
		_glass.draw_polyline(points, Color(LEAD, fade), 11.0, true)
		_glass.draw_polyline_colors(points, light, 7.0, true)
		_glass.draw_polyline_colors(points, core, 2.5, true)
	if age < 0.0:
		var size := smoothstep(0.0, 0.23, t)
		if size > 0.0:
			_bead(points[-1], points[-2].direction_to(points[-1]).angle(), size, 1.0)


func _bead(at: Vector2, angle: float, size: float, alpha: float) -> void:
	_glass.draw_set_transform(at, angle, Vector2.ONE * size)
	_glass.draw_circle(Vector2.ZERO, 24.0, Color(HONEY, 0.18 * alpha))
	_glass.draw_circle(Vector2.ZERO, 17.0, Color(HONEY, 0.40 * alpha))
	var tip := Vector2(18, 0)
	var cut := Vector2(0, -12)
	var gem := PackedVector2Array([tip, cut, -tip, -cut])
	var colours := PackedColorArray([CORE, HONEY, AMBER, HONEY])
	for i: int in colours.size():
		colours[i].a = alpha
	_glass.draw_polygon(gem, colours)
	_glass.draw_colored_polygon(PackedVector2Array([-tip, cut, tip]), Color(CORE, alpha * 0.88))
	gem.append(tip)
	_glass.draw_polyline(gem, Color(LEAD, alpha), 3.5, true)
	_glass.draw_set_transform(Vector2.ZERO)


func _catch(
	at: Vector2, radius: float, angle: float, turn: float, age: float, pulse: float
) -> void:
	# Close around the setting as the count completes. Stay with the number as it moves.
	var t := minf(age / FightTimeline.COUNT, 1.0)
	var span := lerpf(0.54, PI, t * (2.0 - t))
	var alpha := 1.0 - smoothstep(FightTimeline.SWELL_BACK, CATCH, age)
	var start := angle - span
	var end := angle + span
	_glass.draw_arc(
		at, radius, start, end, 48, Color(HONEY, (0.22 + 0.19 * pulse) * alpha), 18, true
	)
	_glass.draw_arc(at, radius, start, end, 48, Color(LEAD, alpha), 9.0 + 2.0 * pulse, true)
	_glass.draw_arc(at, radius, start, end, 48, Color(HONEY, alpha), 5.5 + 2.0 * pulse, true)
	_glass.draw_arc(at, radius, start, end, 48, Color(CORE, alpha), 2.0 + pulse, true)
	if t > 0.5:
		var foot := at + Vector2.DOWN.rotated(turn) * radius
		_bead(foot, turn, smoothstep(0.5, 1.0, t) * 0.62, alpha)
