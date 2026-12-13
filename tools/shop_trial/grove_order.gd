extends Control
## The slots have an order. Which occupants get to attack is up to the fight.

const LEAD := Color("110f0e")
const GLASS := Color("314148")
const AMBER := Color("ffca70")
const IVORY := Color("ffedc8")
const SCALE := 0.32
const STEP := 0.11

var _slots: Array[Vector2] = []
var _numbers: Array[GlassText] = []
var _cut: PackedVector2Array
var _rim: PackedVector2Array
var _caption: GlassText
var _source := -1
var _target := -1
var _drag := 0
var _age := 0.0


func _init(screen: RecruitScreen, center: float) -> void:
	name = "AttackOrder"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = RecruitInput.CARRIED_Z - 1
	size = Vector2(280, 252)
	var top := screen.slot_xy(0).y
	var bottom := screen.slot_xy(GlassScreen.FRONT_SLOTS).y + screen.card_box().y
	var middle := Vector2(L1Layout.stage_size().x * 0.5, (top + bottom) * 0.5)
	position = (Vector2(center, middle.y) - size * 0.5).round()
	var box := screen.card_box() * SCALE
	_cut = Transform2D(0.0, -box * 0.5) * L1CardFace.unit_outline(box)
	_rim = _cut.duplicate()
	_rim.append(_cut[0])
	GlassUi.title(self, "Attack order", size.x * 0.5, 0, 29, IVORY)
	_caption = GlassUi.title(self, "", size.x * 0.5, 215, 26, AMBER)
	for i: int in GlassScreen.BOARD_SLOTS:
		var at := screen.slot_xy(i) + screen.card_box() * 0.5
		var here := (size * 0.5 + (at - middle) * SCALE).round()
		_slots.append(here)
		var number := GlassUi.title(self, str(i + 1), here.x, 0, 27, IVORY)
		number.lining = true
		number.refresh()
		number.position = (here - number.size * 0.5).round()
		_numbers.append(number)
	hide()


func preview(source: int, target: int, drag: int) -> void:
	_source = source
	_target = target
	_caption.words = "Earlier slot" if target < source else "Later slot"
	_caption.refresh()
	_caption.position.x = roundf((size.x - _caption.size.x) * 0.5)
	for i: int in _numbers.size():
		_numbers[i].colour = Color.WHITE if i == target else IVORY
		_numbers[i].modulate.a = 1.0 if i == target else 0.78
		_numbers[i].queue_redraw()
	# Passing through a gap or a gift preview is still the same drag.
	if drag != _drag:
		_drag = drag
		_age = 0.0
	show()
	set_process(true)
	queue_redraw()


## One glint runs across the front, then across the back. Keep the destination
## lit as the pointer moves, without restarting the glint for every slot.
func _process(delta: float) -> void:
	if not visible or _age > (_slots.size() + 1) * STEP:
		set_process(false)
		return
	_age += delta
	queue_redraw()


func _draw() -> void:
	for i: int in _slots.size():
		draw_set_transform(_slots[i], 0)
		var gleam := 1.0 - smoothstep(0.0, 1.4, absf(_age / STEP - i - 0.7))
		var glass := Color("b56924") if i == _target else GLASS
		var edge := Color("847765")
		if i == _target:
			edge = AMBER
			draw_polyline(_rim, Color(AMBER, 0.26), 14, true)
		elif i == _source:
			edge = Color("ddbf8a")
		var fill := glass.lerp(AMBER, 0.27 * gleam)
		draw_colored_polygon(_cut, fill)
		for n: int in 6:
			var a := _rim[n]
			var b := _rim[n + 1]
			var facet := PackedVector2Array([a, b, (a + b) * 0.31])
			var lit := n in [0, 4, 5]
			draw_colored_polygon(facet, fill.lightened(0.18) if lit else fill.darkened(0.35))
		draw_polyline(_rim, LEAD, 6, true)
		draw_polyline(_rim, edge.lerp(IVORY, gleam), 3.0 if i == _target else 1.5, true)
		if gleam > 0:
			draw_line(_cut[5], _cut[0], Color(IVORY, gleam), 4, true)
			draw_line(_cut[0], _cut[1], Color(IVORY, gleam), 4, true)
