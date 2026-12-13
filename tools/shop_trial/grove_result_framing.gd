extends RefCounted
## The practice standings and featured fight share the shop's oak and the guide's cut corners.
## Existing GlassBox buttons keep their hit area, label, pointer events and connections.

const BRONZE := Color("927251")
const SAGE := Color("afe5d8")
const HONEY := Color("ffda97")


static func panel(on: Control, rect: Rect2) -> void:
	var box := GlassUi.pane(on, rect)
	box.layers = [_shade("253740", "10181f")]
	_frame(box, 26, BRONZE)


static func table(on: Control) -> void:
	var box := GlassUi.pane(on, Rect2(936, 275, 788, 382))
	box.name = "Oak"
	box.layers = [
		_shade("130f0b00", "0b0f14b8", 50),
		{"kind": "image", "file": "l1/l1p-oak-top.jpg", "size": "cover"},
	]
	_frame(box, 15, Color("755942"))


static func standing(on: Control, place: int, y: float, you: bool) -> void:
	var winner := place == 1
	if you or winner:
		var band := GlassUi.pane(on, Rect2(175, y - 3, 670, 66))
		band.name = "Champion" if winner else "Player"
		band.layers = [{"kind": "colour", "colour": "213f39" if you else "393027"}]
		_frame(band, 13, Color("806944") if winner else Color("486a63"), false)
	var colour := HONEY if winner else (SAGE if you else GlassUi.MUTED)
	GlassUi.title(on, str(place), 211, y + 13, 26, colour)


static func action(
	on: Control, words: String, at: Vector2, width: int, press: Callable, primary := false
) -> void:
	var box := GlassUi.button(on, words, at, width, press)
	box.layers = [_shade("316f5c", "183f34") if primary else _shade("344954", "1f2e38")]
	var rim := Color("d5a75e") if primary else Color("778c8e")
	_frame(box, 15 if primary else 11, rim)
	if primary:
		GlassParts.add_lit(box, box.polygon_outer)
		var light := box.get_node("Lit") as Control
		light.modulate.a = 0.38
	box.mouse_entered.connect(_rim.bind(box, HONEY))
	box.mouse_exited.connect(_rim.bind(box, rim))


static func _rim(box: GlassBox, colour: Color) -> void:
	box.border_colour = colour
	box.refresh()


static func _frame(box: GlassBox, cut: float, rim: Color, raised := true) -> void:
	box.border_width = 2
	box.border_colour = rim
	box.polygon_outer = _corners(Rect2(Vector2.ZERO, box.box_size), cut)
	box.polygon_inner = _corners(box.padding_rect(), cut - 1)
	box.blend_modes = []
	box.shadows = []
	if raised:
		box.shadows = [
			{"inset": false, "x": 0, "y": 0, "blur": 0, "spread": 3, "colour": "090d10"},
			{"inset": false, "x": 0, "y": 5, "blur": 12, "spread": 2, "colour": "00000070"},
		]
	box.refresh()


static func _corners(rect: Rect2, cut: float) -> PackedVector2Array:
	var a := rect.position
	var b := rect.end
	return PackedVector2Array(
		[
			Vector2(a.x + cut, a.y),
			Vector2(b.x - cut, a.y),
			Vector2(b.x, a.y + cut),
			Vector2(b.x, b.y - cut),
			Vector2(b.x - cut, b.y),
			Vector2(a.x + cut, b.y),
			Vector2(a.x, b.y - cut),
			Vector2(a.x, a.y + cut),
		]
	)


static func _shade(centre: String, edge: String, y := 0) -> Dictionary:
	return {"kind": "radial", "at": [50, y], "stops": [[centre, 0], [edge, 100]]}
