extends L1Room
## Live practice shares the shop's painted room. Only the oak continues past
## the middle of the table. All card, portrait, button and motion layers stay put.

const Numbers := preload("res://tools/shop_trial/grove_fight_numbers.gd")
const INK := Color("100f10")
const BRONZE := Color("927251")
const BONE := Color("f4e9d5")

var _screen: FightScreen
var _rail: float
var _outcome: Inlay


func install(screen: FightScreen) -> void:
	_screen = screen
	screen._gains = Numbers.new(screen)
	name = "FightTable"
	size = screen._stage.size
	_rail = roundf((screen.geom("T0") + screen.geom("T1")) * 0.5)
	# Back contains the old room. The screen rebuilds it every beat.
	screen._back.hide()
	screen._stage.add_child(self)
	screen._stage.move_child(self, screen._slots.get_index())
	_outcome = Inlay.new()
	_outcome.name = "ResultInlay"
	_outcome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outcome.z_index = 6
	_outcome.hide()
	screen._stage.add_child(_outcome)
	for slot: Node in screen._slots.get_children():
		_soften(slot)
	# The results review has already built its first board when it installs us.
	for item: Node in screen._front.get_children():
		_lettering(item)
	screen._slots.child_entered_tree.connect(_soften)
	screen._front.child_entered_tree.connect(_lettering)


func _soften(node: Node) -> void:
	var slot := node as GlassBox
	if slot == null:
		return
	var bonus := CoreUtil.to_dict(slot.get_meta("bonus", {}))
	if not bonus.has("keyword"):
		# Let the grain show through empty seats. Leave Renown and other
		# markings above the recess at full contrast.
		slot.self_modulate = Color(0.47, 0.41, 0.34, 0.55)


func _lettering(node: Node) -> void:
	Numbers.dress(node)
	if node.name == &"Vignette":
		(node as Control).self_modulate.a = 0.48
		return
	var label := node as GlassText
	if label == null:
		return
	var hero: Dictionary = _screen.state.get("hero", {})
	if label.name == &"Turn":
		# Every redraw starts with the turn, including Watch again. Only a
		# result on this same beat will bring its inlay back.
		_outcome.hide()
		_set_type(label, Vector2(122, 169), 27, 155)
	elif label.name == &"OpponentName":
		_set_type(label, Vector2(1798, 252), 23, 194)
	elif label.name == &"Result":
		var centre := Vector2(size.x / 2.0, _rail)
		_set_type(label, centre, 56, 312)
		_outcome.size = Vector2(label.size.x + 92, 82)
		_outcome.position = (centre - _outcome.size / 2.0).round()
		_outcome.queue_redraw()
		_outcome.show()
	elif not label.words.is_empty() and label.words == str(hero.get("name", "")):
		_set_type(label, Vector2(122, 906), 23, 194)


func _set_type(label: GlassText, centre: Vector2, px: int, width: float) -> void:
	label.colour = BONE
	label.font_px = px
	label.stroke_colour = INK
	label.stroke_width = 3
	label.shadow = {}
	label.refresh()
	while label.size.x > width and label.font_px > 15:
		label.font_px -= 1
		label.refresh()
	label.position = (centre - label.size / 2.0).round()


func _draw() -> void:
	super()
	# The same slate as the shop's turn label, set into the two side lights.
	var slate := _piece("l1p-plate.png")
	draw_texture_rect(slate, Rect2(28, 142, 188, 54), false)
	var low := Color(0.70, 0.74, 0.78)
	draw_texture_rect(slate, Rect2(13, 885, 218, 42), false, low)
	draw_texture_rect(slate, Rect2(1689, 231, 218, 42), false, low)


func _draw_middle(middle: Rect2) -> void:
	_tiles(_piece("l1p-oak-top.jpg"), middle, Vector2.ONE * L1Layout.number("room.table.tile"))
	var shade := middle.grow_individual(170, 70, 170, 70)
	_crop(_table_shade, shade, middle)
	# A cooler reflection on the far side, falling off towards the joint.
	var far := Rect2(middle.position, Vector2(middle.size.x, _rail))
	_gradient(far, Color("17202b58"), Color("17202b0a"))
	var clear := Color(0, 0, 0, 0)
	var dark := Color(0, 0, 0, 0.62)
	var x := middle.position.x
	var w := middle.size.x
	var h := middle.size.y
	_gradient(Rect2(x, 0, 88, h), dark, clear, true)
	_gradient(Rect2(middle.end.x - 88, 0, 88, h), clear, dark, true)
	_gradient(Rect2(x, 0, w, 66), dark, clear)
	_gradient(Rect2(x, h - 66, w, 66), clear, dark)
	var lip := _piece("l1p-table-edge.jpg")
	var tile := Vector2(20 * lip.get_size().aspect(), 20)
	_tiles(lip, Rect2(x, h - 20, w, 20), tile, Color("b6aaa1"))
	_tiles(lip, Rect2(x, 0, w, 20), tile, Color("877e78"))
	_gradient(Rect2(x, _rail - 26, w, 22), clear, Color(0, 0, 0, 0.27))
	_gradient(Rect2(x, _rail + 4, w, 22), Color(0, 0, 0, 0.38), clear)
	draw_rect(Rect2(x, _rail - 6, w, 12), INK)
	draw_rect(Rect2(x, _rail - 3, w, 6), Color("3b3530"))
	draw_rect(Rect2(x, _rail - 1, w, 2), BRONZE)
	for at: float in [x + 28, middle.get_center().x, middle.end.x - 28]:
		var point := Vector2(at, _rail)
		var lozenge := PackedVector2Array(
			[
				point + Vector2.LEFT * 18,
				point + Vector2.UP * 11,
				point + Vector2.RIGHT * 18,
				point + Vector2.DOWN * 11
			]
		)
		draw_colored_polygon(lozenge, Color("73604b"))
		lozenge.append(lozenge[0])
		draw_polyline(lozenge, INK, 4, true)


class Inlay:
	extends Control

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var points := PackedVector2Array(
			[
				Vector2(0, h / 2),
				Vector2(31, 0),
				Vector2(w - 31, 0),
				Vector2(w, h / 2),
				Vector2(w - 31, h),
				Vector2(31, h)
			]
		)
		draw_colored_polygon(points, Color("192329"))
		points.append(points[0])
		draw_polyline(points, Color("0e0e0f"), 10, true)
		draw_polyline(points, Color("927251"), 2, true)
