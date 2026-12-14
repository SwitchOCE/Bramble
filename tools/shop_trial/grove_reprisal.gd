extends Node2D
## Bitter Toad and Black Ribbon. The light comes out of the falling card,
## crosses to its killer and splits its glass on the existing destroy beat.

const Art := preload("res://tools/shop_trial/grove_keepsake_view_art.gd")
const LEAD := Color("102821")
const JADE := Color("1ac677")
const LIME := Color("b9ff38")
const LIGHT := Color("faffcb")
const FLASH := 7
const FLIGHT := 20
const CRACK := 29


class Strike:
	var source: String
	var killer: String
	var slot: Vector2
	var ours: bool
	var start: int
	var land: int
	var splash: NodePath
	var ribbon := false
	var destroy: int


var strikes: Array[Strike] = []
var _live: Array[Strike] = []
var _screen: FightScreen
var _clock := 0.0
var _rim := LEAD
var _glass := JADE
var _glint := LIME


func clear() -> void:
	strikes.clear()
	_live.clear()
	hide()


## Only replace the empty red splash of this destroy. A blocked hit shows
## a zero, a simultaneous trade pays nothing and Venomous can also destroy.
func read(screen: FightScreen, plan: FightTimeline) -> void:
	_screen = screen
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var deaths := {}
	for i: int in plan._events.size():
		var event: Dictionary = plan._events[i]
		if event.type == "death":
			deaths[event.uid] = i
		if event.type != "destroy" or i == 0:
			continue
		var trigger: Dictionary = plan._events[i - 1]
		var ribbon: bool = trigger.get("mechanic") == Art.Keepsakes.RIBBON
		# A standing rule has no unit of its own. The log names the ally that fell.
		var uid := CoreUtil.to_int(trigger.get("ribbon_uid" if ribbon else "uid", -1))
		if (
			trigger.type != "trigger"
			or (not ribbon and trigger.mechanic != "destroy_killer")
			or trigger.uid != event.source_uid
			or not deaths.has(uid)
		):
			continue
		var fallen: int = deaths[uid]
		var source: Dictionary = plan._events[fallen]
		if source.get("killer_uid") != event.uid:
			continue
		var strike := Strike.new()
		strike.ribbon = ribbon
		strike.destroy = i
		strike.source = "u%d" % source.uid
		strike.killer = "u%d" % event.uid
		strike.ours = source.side == screen._you()
		strike.slot = screen.unit_xy(CoreUtil.to_int(source.side), CoreUtil.to_int(source.slot))
		strike.land = plan._reveal[i]
		strike.start = maxi(plan._reveal[fallen], strike.land - FLIGHT - FLASH)
		# FightScreen names each hit from its one-based place in the scheduled bursts.
		for j: int in plan.bursts.size():
			var hit := plan.bursts[j]
			if hit.key != strike.killer or hit.frame != strike.land:
				continue
			if hit.amount == 0 and not hit.blocked:
				strike.splash = NodePath("Hit_%d" % (j + 1))
				break
		strikes.append(strike)


## The normal splash keeps ageing under the effect. H can bring it back
## at any point, including while paused. Never edit the saved plan.
func restore() -> void:
	for strike: Strike in strikes:
		_splash(strike, true)
	hide()


func _splash(strike: Strike, show_hit: bool) -> void:
	if strike.splash.is_empty():
		return
	var hit := _screen._front.get_node_or_null(strike.splash) as Control
	if hit != null:
		hit.visible = show_hit


func sync(clock: float) -> bool:
	_clock = clock
	_live.clear()
	for strike: Strike in strikes:
		if clock >= strike.land:
			_splash(strike, false)
		if clock >= strike.start and clock < strike.land + CRACK:
			_live.append(strike)
	visible = not _live.is_empty()
	if visible:
		queue_redraw()
	return visible


## The keeper takes a sinking card out of its slot. Follow that same UID,
## even if its replacement is already there.
func _card(key: String) -> Control:
	var card := _screen._kept_node(key)
	if card != null:
		return card
	var held: Dictionary = (_screen._keeper as FightMotion).dying.get(key, {})
	var sinking: Control = held.get("node")
	return sinking


func _draw() -> void:
	var centre := _screen.card_box() / 2.0
	for strike: Strike in _live:
		var victim := _card(strike.killer)
		if victim == null:
			continue
		_rim = Color("100e19") if strike.ribbon else LEAD
		_glass = Color("d47a50") if strike.ribbon else JADE
		_glint = Color("ffdd9b") if strike.ribbon else LIME
		var pose := victim.get_transform().translated_local(centre + Vector2.UP * 10)
		var age := _clock - strike.land
		if age < 7:
			var source := _card(strike.source)
			var fallen := Transform2D(0.0, strike.slot)
			if source != null:
				fallen = source.get_transform()
			# Keep the lethal number, Standard pin and both stat discs clear.
			var tip := centre + Vector2(0, -76 if strike.ours else 54)
			var start := fallen * tip
			var travel := clampf((strike.land - strike.start) * 0.76, 1, FLIGHT)
			var release := age + travel
			if release < 8:
				_flash(start, start.direction_to(pose.origin), release)
			if release >= 0 and release < travel * 1.56:
				_fly(start, pose.origin, release / travel, age, strike.ribbon)
		if age >= 0:
			_split(pose, age)


func _flash(at: Vector2, way: Vector2, age: float) -> void:
	var rise := smoothstep(-FLASH, 0, age)
	var alpha := rise * (1.0 - smoothstep(0, 8, age))
	draw_circle(at, 26 + 18 * rise, Color(_glass, 0.42 * alpha), true, -1, true)
	draw_circle(at, 15 + 9 * rise, Color(_glint, 0.55 * alpha), true, -1, true)
	for side: float in [-1.0, 1.0]:
		var angle := way.angle() + side * (1.12 - 0.94 * rise)
		_shard(at + way.orthogonal() * side * (32 - 26 * rise), angle, 0.8, alpha)


## A short curved tail and two chips carry the direction even at double speed.
func _fly(start: Vector2, end: Vector2, t: float, age: float, ribbon: bool) -> void:
	var normal := start.direction_to(end).orthogonal()
	# A shallow curve threads the gap between two front-row stat discs.
	var bend := start.lerp(end, 0.5) + normal * clampf(start.distance_to(end) * 0.085, 18, 64)
	var path := PackedVector2Array()
	var fade := 1.0 - smoothstep(0, 7, age)
	for i: int in 13:
		var p := lerpf(maxf(0, t - 0.56), minf(t, 1), i / 12.0)
		var u := p * (0.65 + 0.35 * p)
		path.append(start.lerp(bend, u).lerp(bend.lerp(end, u), u))
	if path[0].distance_to(path[-1]) < 1:
		return
	if ribbon:
		draw_polyline(path, Color(_glint, fade), 19, true)
		draw_polyline(path, Color(_rim, fade), 14, true)
		draw_polyline(path, Color("685078", fade), 4, true)
		var knot := Art.texture(Art.Keepsakes.RIBBON)
		var box := Rect2(path[-1] - Vector2(34, 34), Vector2(68, 68))
		draw_texture_rect(knot, box, false, Color(Color.WHITE, fade))
		return
	draw_polyline(path, Color(JADE, 0.36 * fade), 22, true)
	draw_polyline(path, Color(LEAD, fade), 10, true)
	draw_polyline(path, Color(LIME, fade), 6, true)
	draw_polyline(path, Color(LIGHT, fade), 2, true)
	var angle := path[-3].direction_to(path[-1]).angle()
	if age < 0:
		_shard(path[-1], angle, 1.0, 1.0)
	var spread := sin(PI * minf(t, 1))
	_shard(path[6] + normal * 18 * spread, angle + 0.18, 0.55, fade)
	_shard(path[2] - normal * 12 * spread, angle - 0.32, 0.37, fade)


## The fractures stay on the pane as it starts to go dark. Only the small
## loose pieces spin away. Leave the two lower corners for the numbers.
func _split(pose: Transform2D, age: float) -> void:
	var snap := 1.0 - pow(1.0 - minf(age / 5.0, 1.0), 3)
	var fade := 1.0 - smoothstep(17, CRACK, age)
	var flash := 1.0 - smoothstep(0, 10, age)
	draw_set_transform_matrix(pose)
	draw_circle(Vector2.ZERO, 44 + 21 * snap, Color(_glass, 0.48 * flash), true, -1, true)
	var reach := 0.35 + 0.65 * snap
	_vein(Vector2(-16, -23), Vector2(-10, -41), Vector2(-46, -81), reach, fade)
	_vein(Vector2(21, -16), Vector2(16, -38), Vector2(49, -76), reach, fade)
	_vein(Vector2(31, 7), Vector2(46, -2), Vector2(69, 5), reach, fade)
	_vein(Vector2(6, 33), Vector2(-7, 47), Vector2(3, 102), reach, fade)
	_vein(Vector2(-21, 13), Vector2(-37, 9), Vector2(-68, 49), reach, fade)
	draw_circle(Vector2.ZERO, 7 + 24 * flash, Color(_glint, 0.85 * fade), true, -1, true)
	draw_circle(Vector2.ZERO, 3 + 17 * flash, Color(LIGHT, fade), true, -1, true)
	draw_set_transform(Vector2.ZERO)
	if age < 15:
		var t := age / 15.0
		var out := 1.0 - (1.0 - t) * (1.0 - t)
		for angle: float in [-2.86, -1.62, -0.34, 0.87, 2.05]:
			var chip := Vector2.from_angle(angle) * (12 + 66 * out)
			_shard(pose * chip, angle + t * 2.1, 0.63 - 0.35 * t, 1.0 - t * t)


func _vein(a: Vector2, b: Vector2, c: Vector2, reach: float, alpha: float) -> void:
	var path := PackedVector2Array([Vector2.ZERO, a * reach, b * reach, c * reach])
	draw_polyline(path, Color(_rim, alpha), 10, true)
	draw_polyline(path, Color(_glass, alpha), 6, true)
	draw_polyline(path, Color(LIGHT, alpha), 2, true)


func _shard(at: Vector2, angle: float, size: float, alpha: float) -> void:
	draw_set_transform(at, angle, Vector2.ONE * size)
	var tip := Vector2(31, 0)
	var top := Vector2(-9, -13)
	var heel := Vector2(-21, 2)
	var base := Vector2(-8, 9)
	draw_colored_polygon(PackedVector2Array([tip, top, heel]), Color(_glint, alpha))
	draw_colored_polygon(PackedVector2Array([tip, heel, base]), Color(_glass, alpha))
	draw_polyline(PackedVector2Array([tip, top, heel, base, tip]), Color(_rim, alpha), 4, true)
	draw_line(heel, tip, Color(LIGHT, alpha), 3, true)
	draw_set_transform(Vector2.ZERO)
