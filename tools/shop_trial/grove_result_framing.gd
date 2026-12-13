extends RefCounted
## The practice standings and featured fight share the shop's oak and the guide's cut corners.
## Existing GlassBox buttons keep their hit area, label, pointer events and connections.

const Canopy := preload("res://tools/shop_trial/grove_home.gd")
const BRONZE := Color("927251")
const SAGE := Color("afe5d8")
const HONEY := Color("ffda97")


static func panel(on: Control, rect: Rect2) -> void:
	var box := GlassUi.pane(on, rect)
	box.layers = [_shade("253740", "10181f")]
	_frame(box, 26, BRONZE)


## The two tall lights at the end of a game. The smaller shop overlays
## and the menu keep the plain panel above.
static func result_panel(on: Control, rect: Rect2) -> void:
	var box := GlassUi.pane(on, rect)
	box.layers = [
		_shade("1d2d36d0", "10171dfa"),
		{"kind": "image", "file": "l1/l1z-quarry-slate.jpg", "size": "cover"},
	]
	_frame(box, 26, BRONZE)
	var trim := L1ColumnArt.area(Rect2(Vector2.ZERO, rect.size))
	trim.name = "Tracery"
	trim.draw.connect(_tracery.bind(trim))
	box.add_child(trim)


## Pick up the leaves over the front door. Keep the centre of the glass
## quiet for both titles, including a long opponent name.
static func _tracery(on: Control) -> void:
	var rail := _corners(Rect2(Vector2.ZERO, on.size).grow(-9), 21)
	rail.append(rail[0])
	on.draw_polyline(rail, Color("0c1216"), 6, true)
	on.draw_polyline(rail, Color("948064"), 1.5, true)
	for side: int in [-1, 1]:
		var root := Vector2.ZERO if side == 1 else Vector2(on.size.x, 0)
		on.draw_set_transform(root, 0, Vector2(side, 1))
		var stem := PackedVector2Array(
			[Vector2(9, 112), Vector2(28, 73), Vector2(66, 35), Vector2(158, 9)]
		)
		on.draw_polyline(stem, Canopy.INK, 8, true)
		on.draw_polyline(stem, BRONZE, 2, true)
		Canopy._leaf(on, stem[1], Vector2(73, 92), 11, Color("326256"), Color("578775"))
		Canopy._leaf(on, stem[2], Vector2(128, 62), 13, Color("396754"), Color("668865"))
		Canopy._leaf(on, stem[2], Vector2(100, 13), 8, Color("855330"), Color("d49a50"))
	on.draw_set_transform(Vector2.ZERO)


## The same leaded hearts as the leaderboard. Leave the number legible
## when the ruby goes dark, including a tie at zero.
static func health(on: Control, amount: int, y: float) -> void:
	var heart := RecruitColumns._heart(amount, Rect2(754, y + 4, 52, 52), "left.player_health", 2)
	var value := heart.get_node("Value") as GlassText
	value.family = "display"
	value.lining = true
	L1ColumnArt.fit_number(value, str(maxi(0, amount)), 24, Vector2(26, 23), 34)
	if amount <= 0:
		heart.self_modulate.a = 0.2
		value.colour = GlassUi.MUTED
		value.shadow = {}
	on.add_child(heart)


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
		band.layers = [
			_shade("204a41da", "132723ec") if you else _shade("60472fcf", "2e211ae8"),
			{"kind": "image", "file": "l1/l1p-oak-top.jpg", "size": "cover"},
		]
		_frame(band, 13, Color("b1884d") if winner else Color("619184"), false)
	else:
		var rule := L1ColumnArt.area(Rect2(338, y + 66, 466, 1))
		rule.draw.connect(_rule.bind(rule))
		on.add_child(rule)
	var colour := HONEY if winner else (SAGE if you else GlassUi.MUTED)
	GlassUi.title(on, str(place), 211, y + 13, 26, colour)


static func _rule(on: Control) -> void:
	on.draw_line(Vector2.ZERO, Vector2(on.size.x, 0), Color("a9bba43f"), 1.5, true)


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
