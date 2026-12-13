extends Node
## Light the slot as a reservist takes it. For Molt, part the old frame to either
## side as the new one lights. The fight still owns every card pose and stat disc.

const Tab := preload("res://tools/shop_trial/shift_clarity_glass.gd")
const Post := preload("res://tools/shop_trial/guard_glass.gd")
const Grove := preload("res://tools/shop_trial/grove_motion.gd")
const KeepsakeMotion := preload("res://tools/shop_trial/grove_keepsake_motion.gd")
const Reprisal := preload("res://tools/shop_trial/grove_reprisal.gd")
const RibbonBeat := preload("res://tools/shop_trial/grove_ribbon_beat.gd")
const Volley := preload("res://tools/shop_trial/grove_volley.gd")
const DEPTH := Color("163840")
const SHELL := Color("b9e891")
const CALL := 11.0
const CATCH := 9.0
const SETTLE := 24.0
const GLINT := 12
## Allow a lunge to cross the post, then leave the payout readable on the beam.
const HOLD := 44
const CREAM := Color("fff2cb")


class Arrival:
	var key: String
	var at: Vector2
	var ours: bool
	var molt: bool
	var venomous: bool
	var root: bool
	var frame: int
	var start: int
	var end: int
	var tab: Tab


class Award:
	var from: Array[Vector2] = []
	var at: Vector2
	var amount := 0
	var land: int
	var plate: GlassBox


var enabled := true:
	set(value):
		enabled = value
		set_process(enabled)
		if _fight != null:
			_sync()

var _fight: FightScreen
var _glass := Node2D.new()
var _grove := Grove.new()
var _keepsakes := KeepsakeMotion.new()
var _reprisal := Reprisal.new()
var _ribbon := RibbonBeat.new()
var _volley := Volley.new()
var _plan: FightTimeline
var _arrivals: Array[Arrival] = []
var _active: Array[Arrival] = []
var _awards: Array[Award] = []
var _lit: Array[Award] = []
var _outline: PackedVector2Array


func setup(controller: GameController) -> void:
	_fight = controller.fight
	_glass.name = "SecondShift"
	_glass.z_index = FightGains.DISC_Z - 1
	_glass.hide()
	_glass.draw.connect(_draw_glass)
	_fight._stage.add_child(_glass)
	_grove.z_as_relative = false
	_grove.z_index = 1
	_glass.add_child(_grove)
	_glass.add_child(_keepsakes)
	_glass.add_child(_reprisal)
	_glass.add_child(_ribbon)
	# Above a raised card, under the fight's own damage numbers.
	_volley.z_as_relative = false
	_volley.z_index = GlassPieces.as_int(GlassPieces.rule("fight", ".hit", "z-index")) - 1
	_glass.add_child(_volley)
	_fight.result_shown.connect(_clear)
	var box := L1CardFace.draw_size()
	_outline = Transform2D(0.0, -box / 2.0) * L1CardFace.unit_outline(box)


func _clear() -> void:
	_glass.hide()
	_grove.clear()
	_keepsakes.clear()
	_reprisal.clear()
	_ribbon.clear()
	_volley.clear()
	for cue: Arrival in _arrivals:
		if cue.tab != null:
			cue.tab.hide()
			cue.tab.queue_free()
	for award: Award in _awards:
		if award.plate != null:
			award.plate.hide()
			award.plate.queue_free()
	_active.clear()
	_arrivals.clear()
	_lit.clear()
	_awards.clear()
	_plan = null


func _process(_delta: float) -> void:
	_sync()


func _sync() -> void:
	if not enabled or not _fight.is_playing():
		_reprisal.restore()
		_glass.hide()
		return
	if _fight._clock >= _fight._schedule.result_frame:
		return
	if _plan != _fight._schedule:
		_clear()
		_plan = _fight._schedule
		_read_arrivals()
		_grove.read(_fight, _plan)
		_keepsakes.read(_fight, _plan)
		_reprisal.read(_fight, _plan)
		_ribbon.read(_fight, _plan, _reprisal.strikes)
		_volley.read(_fight, _plan)
	for cue: Arrival in _active:
		cue.tab.hide()
	_active.clear()
	for cue: Arrival in _arrivals:
		if _fight._clock < cue.start or _fight._clock >= cue.end:
			continue
		_active.append(cue)
		if cue.tab == null:
			cue.tab = _make_tab(cue)
		_pose_tab(cue, _fight._clock - cue.frame)
	for award: Award in _lit:
		award.plate.hide()
	_lit.clear()
	for award: Award in _awards:
		var age := _fight._clock - award.land
		if age >= -GLINT and age < HOLD:
			_lit.append(award)
			_pose_award(award, age)
	var moving := _grove.sync(_fight._clock)
	var marked := _keepsakes.sync(_fight._clock)
	var struck := _reprisal.sync(_fight._clock)
	var tied := _ribbon.sync(_fight._clock)
	var flying := _volley.sync(_fight._clock)
	_glass.visible = (
		moving
		or marked
		or struck
		or tied
		or flying
		or not _active.is_empty()
		or not _lit.is_empty()
	)
	if _glass.visible:
		_glass.queue_redraw()


## A step-in can share a Hand-me-down beat and have no separate summon segment.
## Use the actual reveal. Never light a slot before it empties or after the
## arrival has died, even in a chain of replacements in the same slot.
func _read_arrivals() -> void:
	var empty := {}
	var roots := {}
	var live := {}
	var last := {}
	var rewards := {}
	for i: int in _plan._events.size():
		var event: Dictionary = _plan._events[i]
		var kind: String = event["type"]
		if kind == "trigger" and event.mechanic == "thorn_root":
			roots[event.uid] = _plan._reveal[i]
		if kind not in ["reserve", "return", "death", "renown"]:
			continue
		var here := Vector2i(CoreUtil.to_int(event["side"]), CoreUtil.to_int(event["slot"]))
		var frame := _plan._reveal[i]
		if kind == "renown":
			if i > 0 and event.get("permanent", false):
				var arrival: Arrival = last.get(here)
				_record_award(i, here, arrival, rewards)
			continue
		var key := "u%d" % event["uid"]
		if kind == "death":
			empty[here] = frame
			var previous: Arrival = live.get(key)
			if previous != null:
				previous.end = mini(previous.end, frame)
			continue
		if kind == "return" and event.get("mechanic") not in ["locust_molt", "thorn_root"]:
			continue
		var cue := Arrival.new()
		cue.key = key
		cue.at = _fight.unit_xy(here.x, here.y) + _fight.card_box() / 2.0
		cue.ours = here.x == _fight._you()
		cue.molt = kind == "return" and event.mechanic == "locust_molt"
		cue.venomous = "venomous" in event.get("keywords", [])
		cue.root = kind == "return" and event.mechanic == "thorn_root"
		cue.frame = frame
		cue.start = maxi(frame - int(CALL), CoreUtil.to_int(empty.get(here, frame)))
		if cue.root:
			# The returning fighter can trigger Thorns almost at once. Open the
			# clasp on Root's own beat, but only for a confirmed return.
			var trigger: int = roots.get(event.from_uid, frame)
			cue.start = maxi(cue.start, trigger)
		cue.end = frame + int(SETTLE)
		for segment: Dictionary in _plan.segments.get(key, []):
			if segment["kind"] == "attack" and segment["launch"] >= frame:
				cue.end = mini(cue.end, CoreUtil.to_int(segment["launch"]))
		live[key] = cue
		last[here] = cue
		_arrivals.append(cue)


## Colours logs a trigger immediately before the actual Renown gain. Don't show
## a projected amount, a ghost's discarded gain or a different officer's bonus.
func _record_award(i: int, here: Vector2i, cue: Arrival, rewards: Dictionary) -> void:
	var gain: Dictionary = _plan._events[i]
	var source: Dictionary = _plan._events[i - 1]
	if (
		source["type"] != "trigger"
		or source["mechanic"] != "pigeon_shift_colours"
		or source["uid"] != gain["source_uid"]
		or source["side"] != here.x
	):
		return
	var land := _plan._reveal[i] + GLINT
	if cue != null:
		land = maxi(land, cue.end)
	# Two Sergeants can witness the same arrival. Both glints feed one total.
	var award: Award = rewards.get(here)
	if award == null or land > award.land + GLINT:
		award = Award.new()
		award.at = _fight.unit_xy(here.x, here.y) + _fight.card_box() / 2.0
		# The front post meets the transom. A back post's tip would touch
		# the front row's stat discs, so keep its plate inside its own pane.
		award.at.y -= 68.0
		if here.y < GlassScreen.FRONT_SLOTS:
			award.at.y = (_fight.geom("T0") + _fight.geom("T1")) / 2.0
		rewards[here] = award
		_awards.append(award)
	award.land = land
	award.amount += CoreUtil.to_int(gain["amount"])
	var origin := _fight.unit_xy(here.x, CoreUtil.to_int(source["slot"]))
	award.from.append(origin + _fight.card_box() * Vector2(0.5, 0.36))


func _pose_award(award: Award, age: float) -> void:
	if award.plate == null:
		award.plate = GlassParts.counter_plate("+%d" % award.amount, "Renown", "")
		# Sit just above resting cards. A lunging card takes its own two
		# stat discs with it and must pass in front of the entire plaque.
		award.plate.z_as_relative = false
		award.plate.z_index = 1
		award.plate.pivot_offset = award.plate.size / 2.0
		award.plate.position = (award.at - award.plate.pivot_offset).round()
		_glass.add_child(award.plate)
	var size := lerpf(1.08, 0.95, GlassMotion.bezier(GlassMotion.OUT, age / 8.0))
	award.plate.scale = Vector2.ONE * size
	award.plate.modulate.a = smoothstep(-2.0, 1.0, age) * (1.0 - smoothstep(HOLD - 8, HOLD, age))
	award.plate.show()


func _make_tab(cue: Arrival) -> Tab:
	var tab := Tab.new()
	tab._tabs = true
	var ink := SHELL if cue.molt else Post.LIGHT
	var words := "Molt" if cue.molt else "Reserve"
	if cue.root:
		words = "Root"
		ink = Grove.Links.LIGHT
		tab.self_modulate = Color("95ffac")
	if not cue.molt:
		tab.z_as_relative = false
		tab.z_index = 1
		tab.draw.connect(_draw_inlay.bind(cue))
	var title := GlassUi.title(tab, words, 0, 3, 24, ink)
	tab.size = Vector2(ceilf(title.size.x) + 30, 36)
	tab.pivot_offset = tab.size / 2.0
	title.position.x = roundf((tab.size.x - title.size.x) / 2.0)
	_glass.add_child(tab)
	return tab


## At the ends of either row the bare table lets the title stay beside a
## turning card. Between neighbours keep it on the card, above its discs.
func _anchor(cue: Arrival) -> Vector2:
	var dx := cue.at.x - _fight._stage.size.x * 0.5
	var width := _fight.card_box().x
	if absf(dx) < width:
		if cue.venomous:
			return Vector2.UP * 23
		for mark: RibbonBeat.Mark in _ribbon.marks:
			if cue.key in mark.units:
				return Vector2.UP * 23
		return Vector2.UP * 68
	var offset := Vector2(signf(dx) * (_outline[1].x + 54 + cue.tab.size.x / 2), -32)
	# Black Ribbon writes on the oak beside the front left slot. Reserve
	# that space for the whole arrival, even if the caption starts mid-call.
	if cue.at.x == _fight.unit_xy(_fight._you(), 0).x + width / 2:
		for mark: RibbonBeat.Mark in _ribbon.marks:
			if mark.ours != cue.ours or mark.death < 0:
				continue
			var start := maxi(mark.death, mark.land)
			if start < cue.end and start + RibbonBeat.HOLD > cue.start:
				offset.y = 158 if cue.ours else -158
	return offset


func _pose_tab(cue: Arrival, age: float) -> void:
	var tab := cue.tab
	# Leave the top of the new life clear so the returning fangs are visible.
	var center := cue.at + Vector2.UP * (23 if cue.venomous else 68)
	if cue.molt:
		var rise := GlassMotion.bezier(GlassMotion.OUT, (age + 5.0) / 13.0)
		tab.scale = Vector2.ONE * lerpf(0.72, 1.0, rise)
		tab.modulate.a = smoothstep(-5.0, 1.0, age) * _fade(cue)
	else:
		var offset := _anchor(cue)
		center = cue.at + offset
		if not cue.root:
			var travel := 124.0 if offset.x != 0 else 28.0
			var run := GlassMotion.bezier(GlassMotion.INOUT, (age + CALL) / (CALL + CATCH))
			center.y += (1 if cue.ours else -1) * travel * (1.0 - run)
		tab.modulate.a = smoothstep(cue.start, cue.start + 4.0, _fight._clock) * _fade(cue)
		tab.queue_redraw()
	tab.position = (center - tab.pivot_offset).round()
	tab.show()


func _fade(cue: Arrival) -> float:
	return 1.0 - smoothstep(cue.end - 9.0, cue.end, _fight._clock)


func _draw_glass() -> void:
	for cue: Arrival in _active:
		if not cue.molt:
			continue
		var age := _fight._clock - cue.frame
		var alpha := smoothstep(cue.start, cue.start + 4.0, _fight._clock) * _fade(cue)
		_glass.draw_set_transform(cue.at)
		for side: float in [-1.0, 1.0]:
			_shed(age, side, alpha)
	_glass.draw_set_transform(Vector2.ZERO)
	for award: Award in _lit:
		var age := _fight._clock - award.land
		if age < 0.0:
			for origin: Vector2 in award.from:
				_glint(origin, award.at, 1.0 + age / GLINT)


func _glint(origin: Vector2, goal: Vector2, t: float) -> void:
	var bend := Vector2(origin.x, goal.y)
	var path := PackedVector2Array()
	for i: int in 10:
		var along := GlassMotion.ez("arrive", lerpf(maxf(0.0, t - 0.30), t, i / 9.0))
		path.append(origin.lerp(bend, along).lerp(bend.lerp(goal, along), along))
	if t > 0.0:
		_glass.draw_polyline(path, DEPTH, 6.0, true)
		_glass.draw_polyline(path, CREAM, 3.0, true)
	var star := PackedVector2Array(
		[Vector2.UP * 12, Vector2.RIGHT * 6, Vector2.DOWN * 12, Vector2.LEFT * 6]
	)
	_glass.draw_set_transform(path[-1], t * PI)
	_glass.draw_circle(Vector2.ZERO, 15.0, Color(Post.TEAL, 0.36), true, -1, true)
	_glass.draw_colored_polygon(star, CREAM)
	_glass.draw_set_transform(Vector2.ZERO)


## Draw on the tab's own layer so even the bright lines pass under a lunge.
func _draw_inlay(cue: Arrival) -> void:
	var tab := cue.tab
	var age := _fight._clock - cue.frame
	var offset := _anchor(cue)
	if cue.root:
		# A pair of glass leaves opens where the call would have its arrow.
		var bud := Vector2(tab.size.x / 2, -1)
		var spread := lerpf(0.3, 1.0, smoothstep(-CALL, 3.0, age))
		for side: float in [-1, 1]:
			var leaf := PackedVector2Array(
				[Vector2(0, 0), Vector2(5, -14), Vector2(23, -19), Vector2(16, -5)]
			)
			var growth := Vector2(side * spread, 1.0)
			leaf = Transform2D.IDENTITY.scaled(growth).translated(bud) * leaf
			tab.draw_colored_polygon(leaf, Grove.Links.LIGHT)
			tab.draw_line(bud, leaf[2], Grove.Links.GLASS, 4.0, true)
			leaf.append(bud)
			tab.draw_polyline(leaf, Grove.Links.LEAD, 3.0, true)
	else:
		var way := -1.0 if cue.ours else 1.0
		var center := tab.pivot_offset + Vector2.DOWN * way * (tab.size.y / 2 + 5)
		var arrow := PackedVector2Array(
			[center + Vector2(-18, 0), center + Vector2(0, 12 * way), center + Vector2(18, 0)]
		)
		_trace(tab, arrow, Post.TEAL, 1.0)
	tab.draw_set_transform(cue.at - tab.position)
	if offset.x != 0:
		var edge := signf(offset.x)
		var at := Vector2(edge * _outline[1].x, clampf(offset.y, -82, 82))
		var tip := offset - Vector2(edge * tab.size.x / 2, 0)
		var bend := tip + Vector2(-edge * 36, 0)
		var tint := Grove.Links.GLASS if cue.root else Post.TEAL
		var lit := 1.0 if cue.root else smoothstep(-1.0, CATCH, age)
		_trace(tab, PackedVector2Array([at, bend, tip]), tint, lit)
	for side: float in [-1.0, 1.0]:
		if cue.root:
			_sprout(tab, age, side)
		else:
			_call(tab, age, side, cue.ours)
	tab.draw_set_transform(Vector2.ZERO)


## Two silver edges run in from the owner's side. The beams meet at the tip.
func _call(tab: Tab, age: float, side: float, ours: bool) -> void:
	var head := GlassMotion.bezier(GlassMotion.INOUT, (age + CALL) / (CALL + CATCH))
	var tail := GlassMotion.bezier(GlassMotion.IN, (age - 1.0) / (SETTLE - 1.0))
	if head - tail < 0.001:
		return
	var path := PackedVector2Array()
	var edge := _outline[1] + Vector2(4, -2)
	var tip := _outline[0] - Vector2(0, 4)
	for j: int in 25:
		var t := lerpf(tail, head, j / 24.0)
		var point := edge.lerp(tip, clampf((t - 0.68) / 0.32, 0.0, 1.0))
		if t < 0.68:
			point.y = lerpf(-edge.y, edge.y, t / 0.68)
		path.append(point * Vector2(side, 1 if ours else -1))
	_trace(tab, path, Post.TEAL, 1.0)
	if head < 1.0:
		tab.draw_circle(path[-1], 9.0, Color(Post.TEAL, 0.35), true, -1, true)
		tab.draw_circle(path[-1], 4.0, Post.LIGHT, true, -1, true)


## The two old shoulders hinge apart and fade. A smaller, brighter frame
## closes inside them. Nothing sweeps through the Molt stat gain.
func _shed(age: float, side: float, alpha: float) -> void:
	var split := GlassMotion.bezier(GlassMotion.INOUT, (age + 5.0) / 20.0)
	var seal := GlassMotion.bezier(GlassMotion.OUT, age / 14.0)
	var hinge := Vector2(side * _outline[1].x, 44.0)
	var crown := _outline[0]
	var elbow := _outline[1] * Vector2(side, 1)
	var opened := Transform2D(side * split * 0.115, hinge)
	var old := PackedVector2Array([hinge, opened * (elbow - hinge), opened * (crown - hinge)])
	_trace(_glass, old, Post.SILVER, (1.0 - split * 0.8) * alpha)
	if seal > 0.0:
		var edge := PackedVector2Array([hinge, elbow, crown])
		var scale_to_fit := Vector2.ONE * lerpf(0.80, 1.0, seal)
		_trace(_glass, Transform2D.IDENTITY.scaled(scale_to_fit) * edge, SHELL, seal * alpha)


## The shop's two green clasps grow up the jambs as Root brings the unit back.
func _sprout(tab: Tab, age: float, side: float) -> void:
	var t := GlassMotion.bezier(GlassMotion.OUT, (age + CALL) / (CALL + 12.0))
	var x := _outline[1].x * side
	var tip := Vector2(x, lerpf(46, -67, t))
	var foot := Vector2(x, 48)
	_trace(tab, PackedVector2Array([foot, tip]), Grove.Links.GLASS, 1.0)
	var at := foot.lerp(tip, 0.40)
	var leaf := PackedVector2Array(
		[at + Vector2(0, -15), at + Vector2(10, 0), at + Vector2(0, 15), at - Vector2(10, 0)]
	)
	tab.draw_colored_polygon(leaf, Grove.Links.LIGHT)
	leaf.append(leaf[0])
	tab.draw_polyline(leaf, Grove.Links.LEAD, 3, true)


func _trace(canvas: CanvasItem, path: PackedVector2Array, tint: Color, alpha: float) -> void:
	canvas.draw_polyline(path, Color(tint, 0.22 * alpha), 18.0, true)
	canvas.draw_polyline(path, Color(DEPTH, alpha), 9.0, true)
	canvas.draw_polyline(path, Color(tint, alpha), 6.0, true)
	canvas.draw_polyline(path, Color(Post.LIGHT, 0.9 * alpha), 2.0, true)
