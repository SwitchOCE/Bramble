extends Node2D
## The Eighth Plague. A wing folds out of the falling ally, joins the Locust,
## then breaks into a small flight of violet and amber glass on its jab.

const LEAD := Color("210f30")
const VIOLET := Color("a763ff")
const LILAC := Color("ebceff")
const AMBER := Color("ffac2f")
const LIGHT := Color("fffbd5")
const SCATTER := 12
const MAX_WINGS := 7


class Shot:
	var source: String
	var target: String
	var wings: int
	var start: int
	var launch: int
	var land: int
	var fallen: Vector2
	var down: float
	var back: bool


var shots: Array[Shot] = []
var _live: Array[Shot] = []
var _screen: FightScreen
var _clock := 0.0


func clear() -> void:
	shots.clear()
	_live.clear()
	hide()


## The trigger's reveal is the previous event's frame. Several beats can
## start together. Use the source's scheduled pulse and the recipient's
## matching burst, never the gap between log entries or a combo's total.
func read(screen: FightScreen, plan: FightTimeline) -> void:
	_screen = screen
	var deaths: Array[int] = []
	for i: int in plan._events.size():
		var event: Dictionary = plan._events[i]
		if event.type == "attack":
			deaths.clear()
		if event.type == "death":
			if event.get("stagger_at", 0) == 0:
				deaths.clear()
			deaths.append(i)
		if event.type != "trigger" or event.mechanic != "locust_plague":
			continue
		var next := i + 1
		# A partial absorption can precede the actual damage.
		if next < plan._events.size() and plan._events[next].type == "prevented":
			next += 1
		if next >= plan._events.size():
			continue
		var hit: Dictionary = plan._events[next]
		if (
			hit.type != "damage"
			or hit.source_uid != event.uid
			or hit.side == event.side
			or hit.get("from_attack", true)
			or hit.amount <= 0
		):
			continue
		var shot := _match(plan, next)
		if shot == null:
			continue
		_lead_in(shot, plan, event, deaths)
		shots.append(shot)


static func _match(plan: FightTimeline, i: int) -> Shot:
	var hit: Dictionary = plan._events[i]
	var source := "u%d" % hit.source_uid
	var target := "u%d" % hit.uid
	var land := plan._reveal[i]
	for beat: Dictionary in plan.segments.get(source, []):
		if beat.kind != "pulse" or beat.land != land or beat.from >= land:
			continue
		for burst: Dictionary in plan.bursts:
			if burst.frame != land or burst.key != target or burst.dealt != hit.amount:
				continue
			if burst.blocked:
				continue
			var shot := Shot.new()
			shot.source = source
			shot.target = target
			shot.wings = mini(CoreUtil.to_int(hit.amount), MAX_WINGS)
			shot.launch = beat.from
			shot.start = shot.launch
			shot.land = land
			shot.back = hit.slot >= GlassScreen.FRONT_SLOTS
			var role := "taken" if burst.taken else "dealt"
			shot.down = GlassPieces.number("stage.fight.hit.%s_down_per_h" % role)
			return shot
	return null


## With two friendly deaths and no explicit attribution, let the Locust
## do all the talking. Never point to a replacement occupying the old slot.
func _lead_in(shot: Shot, plan: FightTimeline, event: Dictionary, deaths: Array[int]) -> void:
	var cause := -1
	for i: int in deaths:
		var death: Dictionary = plan._events[i]
		if death.side != event.side or death.uid != event.get("stagger_cause", death.uid):
			continue
		if cause >= 0:
			return
		cause = i
	if cause < 0:
		return
	var gap := shot.launch - plan._reveal[cause]
	if gap < 5 or gap > 28:
		return
	var ally: Dictionary = plan._events[cause]
	var slot := _screen.unit_xy(CoreUtil.to_int(ally.side), CoreUtil.to_int(ally.slot))
	shot.fallen = slot + _screen.card_box() * Vector2(0.5, 0.64)
	shot.start = plan._reveal[cause]


func sync(clock: float) -> bool:
	_clock = clock
	_live.clear()
	for shot: Shot in shots:
		if clock >= shot.start and clock < shot.land + SCATTER:
			_live.append(shot)
	visible = not _live.is_empty()
	if visible:
		queue_redraw()
	return visible


func _draw() -> void:
	for shot: Shot in _live:
		var source := _screen._kept_node(shot.source)
		var target := _screen._kept_node(shot.target)
		if source == null or target == null:
			continue
		var box := _screen.card_box()
		var end := target.position + box * Vector2(0.5, shot.down)
		var centre := source.get_transform() * (box * 0.5)
		var start := centre + centre.direction_to(end) * 47
		if _clock < shot.launch:
			var t := (_clock - shot.start) / (shot.launch - shot.start)
			_gather(shot.fallen, start, t)
			continue
		var age := _clock - shot.land
		var along := 1.0 + age / (shot.land - shot.launch)
		_dart(start, end, along, age, shot)


func _gather(start: Vector2, end: Vector2, t: float) -> void:
	var bow := start.direction_to(end).orthogonal() * 52
	var u := smoothstep(0, 1, t)
	var at := start.lerp(end, u) + bow * sin(u * PI)
	var way := end - start + bow * PI * cos(u * PI)
	var size := 0.55 + 0.33 * sin(PI * t)
	_wing(at, way.angle(), size, 1.0)


## The flight speeds up into the hit. On the fast clock only a few
## drawings separate the cards, so keep a short wake into the contact.
func _dart(start: Vector2, end: Vector2, t: float, age: float, shot: Shot) -> void:
	var count := shot.wings
	var normal := start.direction_to(end).orthogonal()
	var bow := normal * clampf(start.distance_to(end) * 0.065, 14, 50)
	# Bank out to the far file before cutting back in. A straight flight
	# to a back-row target can look like a hit on its front neighbour.
	if shot.back and not is_equal_approx(start.x, end.x):
		bow = normal * signf(normal.x * (end.x - start.x)) * 100
	var head := minf(t, 1.0)
	var bend := 0.24 + count * 0.045
	var u := head * (1.0 - bend + head * bend)
	var at := start.lerp(end, u) + bow * sin(u * PI)
	var angle := (end - start + bow * PI * cos(u * PI)).angle()
	if t > 0.0 and age < 6.0:
		_wake(start, end, u, bow, 1.0 - smoothstep(0, 6, age))
	if age >= 0:
		_scatter(end, angle, age, count)
		return
	var way := Vector2.from_angle(angle)
	var span := 0.55 + 0.45 * sin(head * PI)
	for j: int in range(count - 1, -1, -1):
		var side := 0 if j == 0 else (1 if j % 2 else -1)
		var row := ceilf(j * 0.5)
		var spread := side * (18 + row * 6 + 7 * sin(head * TAU * 2 + j)) * span
		var point := at - way * (row * 28 * span) + way.orthogonal() * spread
		var tilt := side * (0.4 + 0.26 * cos(head * TAU * 2 + j))
		_wing(point, angle + tilt, 1.0 if j == 0 else 0.68 - row * 0.06, 1.0)


func _wake(start: Vector2, end: Vector2, u: float, bow: Vector2, fade: float) -> void:
	var tail := PackedVector2Array()
	var glass := PackedColorArray()
	var glint := PackedColorArray()
	var edge := PackedColorArray()
	for j: int in 11:
		var fraction := j / 10.0
		var k := u - minf(u, 0.52 * fade) * (1.0 - fraction)
		tail.append(start.lerp(end, k) + bow * sin(k * PI))
		edge.append(Color(LEAD, fraction * fade))
		glass.append(Color(VIOLET, fraction * fade * 0.55))
		glint.append(Color(LILAC, sqrt(fraction) * fade))
	draw_polyline_colors(tail, glass, 15, true)
	draw_polyline_colors(tail, edge, 8, true)
	draw_polyline_colors(tail, glint, 3.5, true)


func _scatter(end: Vector2, angle: float, age: float, count: int) -> void:
	var t := age / SCATTER
	var ease_out := 1.0 - (1.0 - t) * (1.0 - t)
	var alpha := 1.0 - smoothstep(0.24, 1, t)
	draw_circle(end, 42 + 16 * ease_out, Color(VIOLET, 0.4 * alpha), true, -1, true)
	for j: int in count + 1:
		var turn := angle + PI * (0.5 + j * 2.0 / (count + 1))
		var at := end + Vector2.from_angle(turn) * (37 + 39 * ease_out)
		_wing(at, turn + t * 1.9, 0.66 - 0.33 * t, alpha)


## Amber forewing and violet hindwing share a bright central vein.
func _wing(at: Vector2, angle: float, size: float, alpha: float) -> void:
	draw_set_transform(at, angle, Vector2.ONE * size)
	var tip := Vector2(26, 0)
	var shoulder := Vector2(1, -11)
	var back := Vector2(-25, -12)
	var cut := Vector2(-31, -4)
	var heel := Vector2(-15, 10)
	var seam := Vector2(-7, 1)
	var outline := PackedVector2Array([tip, shoulder, back, cut, heel, tip])
	draw_colored_polygon(outline.slice(0, -1), Color(VIOLET, alpha))
	draw_colored_polygon(PackedVector2Array([tip, shoulder, back, seam]), Color(AMBER, alpha))
	draw_polyline(PackedVector2Array([shoulder, seam, cut]), Color(LEAD, alpha), 2, true)
	draw_polyline(PackedVector2Array([back, seam, tip]), Color(LIGHT, alpha), 3, true)
	draw_polyline(outline, Color(LEAD, alpha), 4, true)
	draw_polyline(PackedVector2Array([back, shoulder, tip]), Color(LIGHT, alpha), 2, true)
	draw_set_transform(Vector2.ZERO)
