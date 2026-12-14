extends Control
## A socket in the table. Both the silver binding and the glass behind the
## occupant stay put when the card is lifted, moved, or sold.

const LEAD := Color("101d21")
const SILVER := Color("c1d6d5")
const LIGHT := Color("ecfff9")
const TEAL := Color("57c8b7")

const FirstSpells := preload("res://src/table/first_spells.gd")

var tight := false
var fallow := false:
	set(value):
		fallow = value
		_refresh()
var occupied := false:
	set(value):
		if occupied != value:
			occupied = value
			queue_redraw()
			_refresh()

var _harvest: GlassText


func _refresh() -> void:
	if _harvest == null:
		return
	_harvest.visible = fallow and not (tight and occupied)
	_harvest.words = "No harvest" if occupied else "+%d Renown" % FirstSpells.RENOWN
	_harvest.refresh()
	_harvest.position.x = roundf(70 - _harvest.size.x * 0.5)
	_harvest.z_index = RecruitInput.CARRIED_Z - 1 if occupied else 0


func _ready() -> void:
	name = "GuardGlass"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words := GlassUi.title(self, "Guard post", 70, 165, 23, LIGHT)
	words.stroke_colour = LEAD
	words.stroke_width = 4
	words.refresh()
	_harvest = GlassUi.title(self, "", 70, 191, 20, Color("ffe5ab"))
	_harvest.stroke_colour = LEAD
	_harvest.stroke_width = 4
	_refresh()


func _draw() -> void:
	var box := L1CardFace.draw_size()
	var inset := Vector2(3, 3) if tight else Vector2(6, 7)
	var frame := Transform2D(0.0, -inset) * L1CardFace.unit_outline(box + 2.0 * inset)
	_inlay(frame)
	frame.append(frame[0])
	draw_polyline(frame, Color("080d10"), 7.0 if tight else 11.0, true)
	draw_polyline(frame, SILVER, 5.0 if tight else 7.0, true)
	draw_polyline(frame, Color("214451"), 3.0 if tight else 4.0, true)
	draw_polyline(frame, TEAL, 1.5 if tight else 2.0, true)
	# An escutcheon riveted to the left jamb remains visible around a full slot.
	if occupied:
		_shield(Vector2(-6, 104) if tight else Vector2(-10, 104), 0.24 if tight else 0.34)
	else:
		_shield(Vector2(70, 104), 1.0)


## Deep blue at the rebate, lighter cut panes under the shield.
func _inlay(frame: PackedVector2Array) -> void:
	var heart := Vector2(70, 104)
	var panes: Array[Color] = [
		Color("27575c"),
		Color("1b484b"),
		Color("163840"),
		Color("1b3d49"),
		Color("1d4d51"),
		Color("326365")
	]
	for i: int in frame.size():
		var a := frame[i]
		var b := frame[(i + 1) % frame.size()]
		var mid := a.lerp(b, 0.5).lerp(heart, 0.2)
		var shade := Color("0a151c")
		var glass := panes[i]
		draw_polygon(
			PackedVector2Array([a, b, mid]), PackedColorArray([shade, shade, glass.darkened(0.36)])
		)
		draw_polygon(
			PackedVector2Array([a, mid, heart]),
			PackedColorArray([shade, glass.darkened(0.14), glass])
		)
		draw_polygon(
			PackedVector2Array([mid, b, heart]),
			PackedColorArray([glass.darkened(0.3), shade, glass.lightened(0.07)])
		)
		draw_polyline(PackedVector2Array([a, mid, b]), Color("08191e99"), 2.2, true)
		draw_line(a, heart, Color("07191f80"), 2.2, true)


func _shield(at: Vector2, k: float) -> void:
	draw_set_transform(at, 0.0, Vector2.ONE * k)
	var panes := PackedVector2Array(
		[
			Vector2(0, -43),
			Vector2(19, -35),
			Vector2(35, -34),
			Vector2(32, 4),
			Vector2(24, 23),
			Vector2(0, 44),
			Vector2(-24, 23),
			Vector2(-32, 4),
			Vector2(-35, -34),
			Vector2(-19, -35),
			Vector2(0, -43)
		]
	)
	var glass: Array[Color] = [
		Color("4e9fa6"),
		Color("27565e"),
		Color("236f77"),
		Color("1c515a"),
		Color("287a7c"),
		Color("43a59d"),
		Color("64d0b7"),
		Color("3ab0a4"),
		Color("7cdbcc"),
		Color("9ce4d2")
	]
	for i: int in glass.size():
		var piece := PackedVector2Array([Vector2.ZERO, panes[i], panes[i + 1]])
		draw_colored_polygon(piece, glass[i])
		draw_line(Vector2.ZERO, panes[i], Color("1a3845"), 1.4, true)
	draw_polyline(panes, LEAD, 11, true)
	draw_polyline(panes, SILVER, 5, true)
	draw_polyline(panes.slice(7), LIGHT, 3, true)
	var star := PackedVector2Array(
		[
			Vector2(0, -28),
			Vector2(5, -8),
			Vector2(20, -4),
			Vector2(5, 0),
			Vector2(0, 26),
			Vector2(-5, 0),
			Vector2(-20, -4),
			Vector2(-5, -8)
		]
	)
	draw_colored_polygon(star, LIGHT)
	draw_set_transform(Vector2.ZERO)
