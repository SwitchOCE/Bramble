extends Node2D
## One proposed formation. Bake its paths once and move only the lit glass.

const LEAD := Color("442414")
const HONEY := Color("ffb738")
const CORE := Color("fff4b8")
const INK := Color("21160f")
const DWELL := 0.18
const REVEAL := 0.12

var inspecting := false
var _screen: RecruitScreen
var _from: int
var _heirs: Array[int]
var _paths: Array[Curve2D] = []
var _beads: Array[Node2D] = []
var _age := 0.0


func show_gift(screen: RecruitScreen, source: int, destination: int, gift: Dictionary) -> void:
	name = "HandMeDown"
	z_index = RecruitInput.CARRIED_Z
	_screen = screen
	_from = gift.get("giver", destination)
	_heirs = gift["heirs"]
	var times: int = gift.get("times", 1)
	var cue := "First of %d gifts" % times if times > 1 else "If this dies now"
	_caption(_from, cue, 23 if inspecting else 21, Color("ffe7bb"))
	for heir: int in _heirs:
		_caption(heir, "+%d Attack" % gift["attack"], 26, CORE)
	# Reading a card never starts a looping flight. The same numbers stay put
	# when the player picks up the giver and the thread takes over.
	if inspecting:
		modulate.a = 0.0
		return
	# The proposed slot, under the carry. The thread stays in front of it.
	var rims := Node2D.new()
	rims.z_index = -2
	rims.draw.connect(_draw_rims.bind(rims))
	add_child(rims)
	if source != destination and screen._board.has_unit(destination):
		_swap(source, destination)
	for heir: int in _heirs:
		_paths.append(_path(_center(_from), _center(heir)))
		var bead := Node2D.new()
		bead.draw.connect(_draw_bead.bind(bead))
		add_child(bead)
		_beads.append(bead)
	_process(0.0)


func _center(slot: int) -> Vector2:
	return _screen.slot_xy(slot) + _screen.card_box() * 0.5


## Like a hand swap, show the displaced card in the gap it would fill.
func _swap(source: int, destination: int) -> void:
	var card: Dictionary = _screen.state["board"][destination]
	var ghost := _screen._unit_card(card, _screen.card_box().y)
	ghost.name = "SwapGhost"
	ghost.position = _screen.slot_xy(source)
	ghost.modulate = Color(0.78, 0.88, 1.0, 0.62)
	ghost.z_index = -RecruitInput.CARRIED_Z
	var slot: Dictionary = _screen.state["slots"][source]
	var renown := CoreUtil.to_int(slot.get("renown", 0))
	var difference := renown - CoreUtil.to_int(card.get("renown", 0))
	ghost.max_health += difference
	ghost.set_numbers(ghost.attack + difference, ghost.health + difference)
	add_child(ghost)


func _caption(slot: int, words: String, px: int, tint: Color) -> void:
	var label := GlassText.new()
	label.words = words
	label.font_px = px
	label.weight = 700
	label.colour = tint
	label.stroke_width = 6.0
	label.stroke_colour = INK
	label.refresh()
	var edge := -1.0 if slot < GlassScreen.FRONT_SLOTS else 1.0
	var at := _center(slot) + Vector2(0, edge * (_screen.card_box().y * 0.5 + 19.0))
	label.position = (at - label.size * 0.5).round()
	add_child(label)


## Along the outer shoulders for neighbours in a row. Between the rows the
## thread follows the gutters, turning on the points of the staggered cards.
func _path(a: Vector2, b: Vector2) -> Curve2D:
	var curve := Curve2D.new()
	var half := _screen.card_box() * 0.5
	var side := signf(b.x - a.x)
	if a.y == b.y:
		var edge := -1.0 if _from < GlassScreen.FRONT_SLOTS else 1.0
		var start := a + Vector2(side * 32.0, edge * (half.y - 15))
		var end := b + Vector2(-side * 32.0, edge * (half.y - 15))
		var bow := minf(65.0, absf(end.x - start.x) * 0.34)
		curve.add_point(start, Vector2.ZERO, Vector2(side * bow, edge * 31.0))
		curve.add_point(end, Vector2(-side * bow, edge * 31.0))
		return curve
	var down := signf(b.y - a.y)
	var step := (_screen.slot_xy(1).x - _screen.slot_xy(0).x) * 0.5
	if absf(b.x - a.x) <= step:
		# In the narrow channel beside the front unit, right to the back one's crown.
		var front := a if down > 0.0 else b
		var back := b if down > 0.0 else a
		var flank := front + Vector2(side * down * half.x, 1.0)
		var crown := back - Vector2(0, half.y + 2.0)
		var turn := Vector2(back.x, flank.y + 14)
		if down > 0.0:
			curve.add_point(flank, Vector2.ZERO, turn - flank)
			curve.add_point(crown, Vector2(0, -35))
		else:
			curve.add_point(crown, Vector2.ZERO, Vector2(0, -35))
			curve.add_point(flank, turn - flank)
		return curve
	var half_steps := roundi(absf(b.x - a.x) / step)
	for i: int in range(half_steps + 1):
		var level := a.y + down * (half.y + 11) if i % 2 == 0 else b.y - down * (half.y + 11)
		var p := Vector2(a.x + side * i * step, level)
		var bend := Vector2(side * 12, 0)
		curve.add_point(p, -bend, bend)
	return curve


func _process(delta: float) -> void:
	_age += delta
	if inspecting:
		modulate.a = smoothstep(DWELL, DWELL + REVEAL, _age)
		if _age >= DWELL + REVEAL:
			set_process(false)
		return
	for i: int in _paths.size():
		var path := _paths[i]
		var distance := path.get_baked_length()
		var t := fmod(_age + 0.12, 1.18) / 0.96
		var bead := _beads[i]
		bead.transform = path.sample_baked_with_rotation(distance * minf(t, 1.0), true)
		bead.modulate.a = smoothstep(0, 0.12, t) * (1.0 - smoothstep(0.78, 1.0, t))


func _draw() -> void:
	if inspecting:
		for heir: int in _heirs:
			_light_attack(heir)
		return
	for path: Curve2D in _paths:
		var points := path.get_baked_points()
		draw_polyline(points, Color(HONEY, 0.15), 17, true)
		draw_polyline(points, LEAD, 8, true)
		draw_polyline(points, HONEY, 5, true)
		draw_polyline(points, CORE, 1.5, true)
		var tip := points[-1]
		var aim := (tip - path.sample_baked(path.get_baked_length() - 14)).angle()
		draw_set_transform(tip, aim)
		var arrow := PackedVector2Array([Vector2(-16, -8), Vector2.ZERO, Vector2(-16, 8)])
		draw_polyline(arrow, LEAD, 9, true)
		draw_polyline(arrow, CORE, 5, true)
		draw_set_transform(Vector2.ZERO)


## Follow the lead into the Attack disc. Leave the number, the keyword pills
## and the space between ranks (including Renown) unobscured.
func _light_attack(slot: int) -> void:
	var origin := _screen.slot_xy(slot)
	var disc := GlassCard.stat_disc("attack")
	var center := origin + Vector2(disc.x, disc.y)
	var radius := disc.z + 8.0
	var at := Vector2(center.x - radius, center.y - 57.0)
	var cut := PackedVector2Array([at - Vector2(0, 56), center - Vector2(radius, 0)])
	for i: int in range(1, 49):
		cut.append(center + Vector2.from_angle(PI + TAU * i / 48.0) * radius)
	draw_polyline(cut, Color(HONEY, 0.25), 16, true)
	draw_polyline(cut, LEAD, 9, true)
	draw_polyline(cut, HONEY, 5, true)
	draw_polyline(cut, CORE, 2, true)
	var gem := PackedVector2Array(
		[at - Vector2(0, 20), at + Vector2(11, 0), at + Vector2(0, 20), at - Vector2(11, 0)]
	)
	draw_polygon(gem, PackedColorArray([CORE, HONEY, Color("b0520f"), CORE]))
	gem.append(gem[0])
	draw_polyline(gem, LEAD, 3, true)
	draw_line(at - Vector2(0, 12), at + Vector2(0, 12), CORE, 3, true)


func _draw_rims(rims: Node2D) -> void:
	_rim(rims, _from, false)
	for heir: int in _heirs:
		_rim(rims, heir, true)


func _rim(rims: Node2D, slot: int, receives: bool) -> void:
	var origin := _screen.slot_xy(slot)
	var offset := Vector2.ONE * (4.0 if receives else 2.0)
	var edge := Transform2D(0, origin - offset)
	var rim := edge * L1CardFace.unit_outline(_screen.card_box() + 2.0 * offset)
	rim.append(rim[0])
	rims.draw_polyline(rim, Color(HONEY, 0.17), 13, true)
	rims.draw_polyline(rim, LEAD, 5, true)
	rims.draw_polyline(rim, HONEY if receives else CORE, 3.0 if receives else 1.5, true)
	if receives:
		var disc := GlassCard.stat_disc("attack")
		var center := origin + Vector2(disc.x, disc.y)
		rims.draw_arc(center, disc.z + 6, 0, TAU, 48, Color(HONEY, 0.35), 10, true)
		rims.draw_arc(center, disc.z + 6, 0, TAU, 48, CORE, 3, true)


func _draw_bead(bead: Node2D) -> void:
	var gem := PackedVector2Array([Vector2(-11, 0), Vector2(0, -7), Vector2(12, 0), Vector2(0, 7)])
	bead.draw_circle(Vector2.ZERO, 19, Color(HONEY, 0.17))
	bead.draw_circle(Vector2.ZERO, 13, Color(HONEY, 0.36))
	bead.draw_colored_polygon(gem, HONEY)
	bead.draw_colored_polygon(Transform2D.IDENTITY.scaled(Vector2.ONE * 0.63) * gem, CORE)
	gem.append(gem[0])
	bead.draw_polyline(gem, LEAD, 2, true)
