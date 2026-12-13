extends Control
## Five leaded lights open into a fan. Only the buttons below the title take input.

const INK := Color("0e1516")
const GOLD := Color("ffdb96")
const MILK := Color("fff0d2")
const MOSS := Color("356657")
const AMBER := Color("db8d34")


func build(
	on: Control, play: Callable, practice: Callable, cards: Callable, leave: Callable
) -> void:
	name = "Canopy"
	size = on.size
	mouse_filter = MOUSE_FILTER_IGNORE
	_fighter("pigeon", "flying-ace", -458, 344, 350, -17)
	_fighter("locust", "husk-sentry", 458, 344, 350, 17)
	_fighter("badger", "tourney-champion", -235, 304, 414, -9)
	_fighter("thorn", "holly-knight", 235, 304, 414, 9)
	_fighter("mouse", "thimble-captain", 0, 279, 466, 0)
	var title := GlassUi.title(on, "Bramble", 960, 498, 138, GOLD)
	title.stroke_width = 12
	title.stroke_colour = INK
	title.refresh()
	GlassUi.title(on, "Lead a woodland band. Outlast seven rivals.", 960, 680, 36, MILK)
	var detail := "Recruit and place your fighters. They battle on their own."
	GlassUi.title(on, detail, 960, 738, 28, Color("c8d9ca"))
	_action(on, "Play", Vector2(960, 867), play, true)
	_action(on, "Practice", Vector2(748, 977), practice)
	_action(on, "Cards", Vector2(960, 977), cards)
	_action(on, "Quit", Vector2(1172, 977), leave)


func _fighter(tribe: String, id: String, x: int, y: int, height: int, angle: int) -> void:
	var pivot := Control.new()
	pivot.name = id
	pivot.mouse_filter = MOUSE_FILTER_IGNORE
	pivot.position = Vector2(960 + x, y)
	pivot.rotation_degrees = angle
	# Turn the right-hand fighters inwards, keeping the silhouettes and their light together.
	if x > 0:
		pivot.scale.x = -1
	add_child(pivot)
	var face := L1CardFace.new()
	face.build(GlassCard.card_size(height), GlassPieces.unit_art(tribe, id))
	face.position = -face.size * 0.5
	var colour := GOLD if x == 0 else Color("8dc7b5")
	var light := L1Light.make(L1Light.Shape.CARD, face.get_rect(), colour, "Halo")
	light.glow(Vector3(3, 12, 0.55), Vector3(6, 64, 0.3)).breathe(5.4, 0.24, absf(x) / 840.0)
	pivot.add_child(light)
	pivot.add_child(face)
	if x == 0:
		return
	face.modulate = Color.WHITE.darkened(0.23 if absi(x) > 300 else 0.08)
	var from := Vector2(960 + x * 0.68, y + 18)
	var fan := pivot.create_tween().set_parallel().set_trans(Tween.TRANS_QUART).set_ease(
		Tween.EASE_OUT
	)
	fan.tween_property(pivot, "position", pivot.position, 0.7).from(from)
	fan.tween_property(pivot, "rotation_degrees", float(angle), 0.7).from(angle * 0.4)


func _action(on: Control, words: String, center: Vector2, press: Callable, main := false) -> void:
	var button := Button.new()
	button.name = "Button_" + words
	button.flat = true
	for state: String in ["hover", "pressed", "hover_pressed", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.size = Vector2(364, 86) if main else Vector2(182, 62)
	button.position = center - button.size * 0.5
	button.pressed.connect(press)
	button.accessibility_name = words
	on.add_child(button)
	if main:
		button.draw.connect(_play_glass.bind(button))
	var colour := MILK if main else Color("dcd3be")
	var label := GlassUi.title(button, words, button.size.x * 0.5, 0, 43 if main else 30, colour)
	label.position.y = roundf((button.size.y - label.size.y) * 0.5)
	var highlight := func() -> void:
		label.colour = GOLD if button.is_hovered() or button.has_focus() else colour
		label.queue_redraw()
	button.mouse_entered.connect(highlight)
	button.mouse_exited.connect(highlight)
	button.focus_entered.connect(highlight)
	button.focus_exited.connect(highlight)


func _play_glass(button: Button) -> void:
	var rim := PackedVector2Array(
		[
			Vector2(0, 43),
			Vector2(43, 0),
			Vector2(321, 0),
			Vector2(364, 43),
			Vector2(321, 86),
			Vector2(43, 86),
			Vector2(0, 43)
		]
	)
	var hot := button.is_hovered() or button.has_focus()
	button.draw_colored_polygon(rim, Color("387d68") if hot else Color("215443"))
	button.draw_polyline(rim, INK, 14, true)
	button.draw_polyline(rim, GOLD if hot else Color("dba454"), 5, true)
	button.draw_line(Vector2(46, 6), Vector2(318, 6), Color("a6fcd64c"), 5, true)
	for x: int in [52, 312]:
		_leaf(button, Vector2(x, 28), Vector2(x, 58), 9, GOLD, AMBER)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("07141380"))
	for side: int in [-1, 1]:
		draw_set_transform(Vector2(960, 592), 0, Vector2(side, 1))
		var stem := PackedVector2Array(
			[
				Vector2(297, 0),
				Vector2(408, 0),
				Vector2(495, -42),
				Vector2(574, -42),
				Vector2(648, -95)
			]
		)
		draw_polyline(stem, INK, 13, true)
		draw_polyline(stem, Color("98753f"), 4, true)
		_leaf(self, stem[1], Vector2(335, -52), 17, MOSS, Color("588669"))
		_leaf(self, stem[1], Vector2(516, 19), 21, Color("4c8160"), MOSS)
		_leaf(self, stem[2], Vector2(463, -114), 15, AMBER, Color("a95427"))
		_leaf(self, stem[3], Vector2(676, -19), 21, MOSS, Color("588669"))
		_leaf(self, stem[3], Vector2(573, -133), 22, Color("518567"), MOSS)
		_leaf(self, stem[4], Vector2(718, -160), 16, AMBER, Color("a95427"))
		_leaf(self, Vector2(106, 376), Vector2(106, 394), 6, GOLD, AMBER)


static func _leaf(on: Control, a: Vector2, b: Vector2, width: float, c: Color, d: Color) -> void:
	var middle := (a + b) * 0.5
	var half := (a - b).orthogonal().normalized() * width
	on.draw_colored_polygon(PackedVector2Array([a, middle - half, b]), c)
	on.draw_colored_polygon(PackedVector2Array([a, middle + half, b]), d)
	on.draw_polyline(PackedVector2Array([a, middle - half, b, middle + half, a]), INK, 4, true)
	on.draw_line(a, b, INK, 2, true)
