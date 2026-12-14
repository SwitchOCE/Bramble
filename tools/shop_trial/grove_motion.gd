extends Node2D
## The player's Seed travels to the Compost chip. A paid Root sends the same
## cut of glass back. Use the replay's display order, reveal frames and totals.

const Links := preload("res://tools/shop_trial/grove_links.gd")
const HEAP := "thorn_compost"
const TRAVEL := 21
const TAIL := 8


class Transfer:
	var deposit: bool
	var slot: int
	var start: int
	var land: int
	var path: Curve2D


var transfers: Array[Transfer] = []
var _live: Array[Transfer] = []
var _changes: Array[Vector2i] = []
var _counter: GlassBox
var _position: Vector2
var _endpoint: Vector2
var _value := -1
var _clock := 0.0


func clear() -> void:
	transfers.clear()
	_live.clear()
	_changes.clear()
	_value = -1
	_hide_counter()
	hide()


func read(screen: FightScreen, plan: FightTimeline) -> void:
	var seeds := {}
	var deaths := {}
	var last_deposit := 0
	for i: int in plan._events.size():
		var event: Dictionary = plan._events[i]
		if event.get("side", -1) != screen._you():
			continue
		var frame := plan._reveal[i]
		match event.type:
			"death":
				deaths[event.uid] = frame
			"trigger":
				if event.mechanic == "thorn_seed":
					seeds[event.uid] = Vector2i(CoreUtil.to_int(event.slot), frame)
				else:
					seeds.erase(event.uid)
			"heap_add", "heap_remove":
				if event.heap != HEAP:
					continue
				var size_after := CoreUtil.to_int(event["size"])
				var uid := CoreUtil.to_int(event.source_uid)
				_changes.append(Vector2i(frame, size_after))
				if event.type == "heap_add" and seeds.has(uid):
					var origin: Vector2i = seeds[uid]
					# Golden Seed can add two copies on one beat. One flight, real total.
					last_deposit = _transfer(true, origin.x, origin.y, frame)
				elif event.type == "heap_remove" and i > 0:
					var back: Dictionary = plan._events[i - 1]
					if _paid_root(back, uid, screen._you()):
						var died: int = deaths.get(uid, frame)
						_transfer(
							false, CoreUtil.to_int(back.slot), maxi(died, last_deposit), frame
						)
	if not transfers.is_empty():
		_anchor(screen)
		for transfer: Transfer in transfers:
			transfer.path = _route(screen, transfer.slot)


## Root logs the new unit before releasing the cost paid by its old UID.
static func _paid_root(back: Dictionary, uid: int, side: int) -> bool:
	return (
		back.type == "return"
		and back.mechanic == "thorn_root"
		and back.side == side
		and back.from_uid == uid
	)


func _transfer(deposit: bool, slot: int, earliest: int, frame: int) -> int:
	var start := maxi(earliest, frame - TRAVEL)
	if not transfers.is_empty():
		var previous: Transfer = transfers.back()
		if previous.deposit == deposit and previous.slot == slot and previous.start == start:
			return previous.land
	var flight := Transfer.new()
	flight.deposit = deposit
	flight.slot = slot
	flight.start = start
	# A Seed can fund its own Root on the same reveal. Never send the payment
	# ahead of the deposit. Let it finish as the returning unit lands.
	flight.land = maxi(frame, start + FightTimeline.DROP_LAND)
	transfers.append(flight)
	return flight.land


## The replay updates an existing chip. If this is the player's first Seed
## the starting view has no Compost at all. Show its count only for these beats.
func _anchor(screen: FightScreen) -> void:
	var counters := screen.targets_of("counter")
	for target: Dictionary in counters:
		if target.get("id") == HEAP:
			var plate: Control = target.node
			_endpoint = plate.position + Vector2(plate.size.x + 14, plate.size.y * 0.5)
			return
	_position = GlassCounters.plate_xy(counters.size(), screen._stage.size.y)
	_set_counter(0)
	_counter.hide()
	_endpoint = _position + Vector2(_counter.size.x + 14, _counter.size.y * 0.5)


func _hide_counter() -> void:
	if _counter != null:
		_counter.hide()
		_counter.queue_free()
		_counter = null


func _set_counter(value: int) -> void:
	if _value == value:
		return
	_hide_counter()
	_counter = GlassParts.counter_plate("Compost", str(value), "")
	_counter.position = _position
	_counter.pivot_offset = _counter.size * 0.5
	add_child(_counter)
	_value = value


## Stay along the transom or the bottom sill, clear of cards and stat discs.
func _route(screen: FightScreen, slot: int) -> Curve2D:
	var box := screen.card_box()
	var at := screen.unit_xy(screen._you(), slot)
	var front := slot < GlassScreen.FRONT_SLOTS
	var y := (screen.geom("T0") + screen.geom("T1")) * 0.5
	var start := at + Vector2(9, 34)
	if not front:
		y = screen._stage.size.y - 28
		start = at + Vector2(box.x * 0.5, box.y)
	var path := Curve2D.new()
	var direction := 1.0 if front else -1.0
	path.add_point(start, Vector2.ZERO, Vector2(-18, -36 * direction))
	path.add_point(Vector2(548, y), Vector2(76, 0), Vector2(-160, 0))
	path.add_point(_endpoint, Vector2(136, 0))
	return path


func sync(clock: float) -> bool:
	_clock = clock
	_live.clear()
	var near := false
	for transfer: Transfer in transfers:
		if clock >= transfer.start and clock < transfer.land + TAIL:
			_live.append(transfer)
		if clock >= transfer.start and clock < transfer.land + 68:
			near = true
	if _counter != null:
		_counter.visible = near
		if near:
			var amount := 0
			var changed := -100
			for update: Vector2i in _changes:
				if update.x > clock:
					break
				changed = update.x
				amount = update.y
			_set_counter(amount)
			_counter.scale = Vector2.ONE * (1.0 + 0.16 * (1.0 - smoothstep(0, 12, clock - changed)))
	visible = not _live.is_empty() or (_counter != null and near)
	if visible:
		queue_redraw()
	return visible


func _draw() -> void:
	for transfer: Transfer in _live:
		var head := minf(_clock, transfer.land)
		var tail := maxf(_clock - TAIL, transfer.start)
		var points := PackedVector2Array()
		var alpha := 1.0 - smoothstep(transfer.land, transfer.land + TAIL, _clock)
		for i: int in 15:
			var frame := lerpf(tail, head, i / 14.0)
			var t := (frame - transfer.start) / (transfer.land - transfer.start)
			var along := GlassMotion.bezier(GlassMotion.INOUT, t)
			var distance := transfer.path.get_baked_length()
			var way := along if transfer.deposit else 1.0 - along
			points.append(transfer.path.sample_baked(distance * way))
		if head > tail:
			draw_polyline(points, Color(Links.GLASS, 0.22 * alpha), 14, true)
			draw_polyline(points, Color(Links.LEAD, alpha), 6, true)
			draw_polyline(points, Color(Links.GLASS, alpha), 3, true)
		var angle := points[-2].direction_to(points[-1]).angle()
		draw_set_transform(points[-1], angle, Vector2.ONE * alpha)
		var cut := PackedVector2Array(
			[Vector2(-16, 0), Vector2(0, -9), Vector2(16, 0), Vector2(0, 9)]
		)
		draw_circle(Vector2.ZERO, 22, Color(Links.GLASS, 0.33 * alpha))
		draw_colored_polygon(cut, Links.GLASS)
		draw_colored_polygon(Transform2D.IDENTITY.scaled(Vector2.ONE * 0.62) * cut, Links.LIGHT)
		cut.append(cut[0])
		draw_polyline(cut, Links.LEAD, 2, true)
		draw_set_transform(Vector2.ZERO)
