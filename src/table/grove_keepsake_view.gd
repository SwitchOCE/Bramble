extends Control
## Pick a keepsake or look back at the shop. The controller keeps the turn paused for input.

signal chosen(id: StringName)

const Keepsakes := preload("res://src/table/grove_keepsakes.gd")
const Art := preload("res://src/table/grove_keepsake_view_art.gd")
const CREAM := Color("ffedc4")
const INK := Color("0f111b")
const SIZE := Vector2(636, 737)

var _offers: Array[StringName]
var _choice: Control
var _return: Control
var _example: String
var _icons: Dictionary[StringName, Control] = {}
var _previews: Dictionary[StringName, GlassBox] = {}


func _init(offers: Array[StringName], example := "") -> void:
	_offers = offers
	_example = example
	name = "KeepsakeChoice"
	size = Vector2(1920, 1080)
	mouse_filter = MOUSE_FILTER_STOP


func _ready() -> void:
	_choice = GlassUi.stage(self)
	var dim := ColorRect.new()
	dim.color = Color("050910cf")
	dim.size = size
	dim.mouse_filter = MOUSE_FILTER_IGNORE
	_choice.add_child(dim)
	GlassUi.title(_choice, "Choose a keepsake", 960, 34, 62, CREAM)
	GlassUi.title(_choice, "Yours for the rest of the game.", 960, 112, 29)
	for i: int in _offers.size():
		_offer(_offers[i], 619 if i == 0 else 1301)
	var look := GlassUi.button(
		_choice, "View shop and board", Vector2(750, 958), 420, _fold.bind(true)
	)
	look.name = "Button_View_board"
	_return = GlassUi.stage(self)
	_return.hide()
	# Use the chosen Keepsake's place in the right window. The shop can show
	# another recruit on the left and a placement hint on the right at once.
	var history := L1Layout.rect("right.past_boards")
	var center := history.get_center().x
	var top := L1Layout.rect("right.auras").end.y
	for i: int in _offers.size():
		var id := _offers[i]
		var icon := badge(id)
		icon.size = Vector2(56, 56)
		icon.position = Vector2(center - 68 + 80 * i, top + 8)
		icon.pivot_offset = icon.size * 0.5
		_return.add_child(icon)
		_icons[id] = icon
		var tip := description(id, _example if id == Keepsakes.STANDARD else "")
		tip.position = Vector2(L1Layout.number("panel.x"), L1Layout.number("room.wall.h") + 12)
		tip.hide()
		_return.add_child(tip)
		_previews[id] = tip
	mouse_exited.connect(_clear_preview)
	var at := Vector2(center - 105, history.position.y - 68)
	var back := GlassUi.button(_return, "Choose keepsake", at, 210, _fold.bind(false))
	var label := back.get_child(0) as GlassText
	label.font_px = 22
	label.refresh()
	label.position = ((back.box_size - label.size) * 0.5).round()
	GlassParts.add_lit(back, GlassParts.round_poly(back.box_size))


func viewing_board() -> bool:
	return _return != null and _return.visible


func _fold(folded: bool) -> void:
	_clear_preview()
	_choice.visible = not folded
	_return.visible = folded


func _clear_preview() -> void:
	preview_at(Vector2(-1, -1))


## The modal still owns every press. These are the same passive badges as the
## owned Keepsake, with a fixed hit area even when the glass lifts on hover.
func preview_at(at: Vector2) -> bool:
	var reading := false
	for id: StringName in _icons:
		var icon := _icons[id]
		var hot := viewing_board() and icon.get_rect().has_point(at)
		icon.scale = Vector2.ONE * (1.12 if hot else 1.0)
		_previews[id].visible = hot
		reading = reading or hot
	return reading


## Use the Auras column for both readings, leaving the formation uncovered.
static func description(id: StringName, example: String, progress := "") -> GlassBox:
	var card := Keepsakes.info(id)
	card["kind_line"] = "Keepsake offer" if progress.is_empty() else "Keepsake"
	var reminders := PackedStringArray([card["detail"]])
	if not example.is_empty():
		reminders.append(example)
	if not progress.is_empty():
		reminders.append(GlassParts.SOURCE_MARK + progress + " this run")
	var tip := GlassParts.tip_text(card, false, reminders)
	tip.scale = Vector2.ONE * (L1Layout.number("panel.w") / tip.size.x)
	return tip


static func badge(id: StringName) -> Control:
	var item := TextureRect.new()
	item.name = String(id)
	item.texture = Art.texture(id)
	item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	item.mouse_filter = MOUSE_FILTER_IGNORE
	item.size = Vector2(68, 68)
	return item


func _offer(id: StringName, x: int) -> void:
	var data := Keepsakes.info(id)
	var tint := Art.tint(id)
	var pane := Control.new()
	pane.name = String(id)
	pane.size = SIZE
	pane.position = Vector2(x - SIZE.x * 0.5, 173)
	pane.mouse_filter = MOUSE_FILTER_IGNORE
	_choice.add_child(pane)
	pane.draw.connect(_window.bind(pane, tint))
	var center := SIZE.x * 0.5
	var medal := badge(id)
	medal.size = Vector2(294, 294)
	medal.position = Vector2(center - 147, 35)
	var light := L1Light.make(L1Light.Shape.CIRCLE, medal.get_rect(), tint, "Light")
	light.glow(Vector3(2, 12, 0.52), Vector3(5, 60, 0.31)).breathe(5.2, 0.22)
	pane.add_child(light)
	pane.add_child(medal)
	GlassUi.title(pane, str(data["name"]), center, 342, 48, tint)
	_text(pane, str(data["text"]), 468, 31, CREAM)
	_text(pane, str(data["detail"]), 579, 25, GlassUi.MUTED)
	var button := GlassUi.button(
		pane, "Take %s" % data["name"], Vector2(center - 194, 641), 388, chosen.emit.bind(id)
	)
	button.name = "Button_" + String(id)
	_light_button(button, id)
	button.mouse_entered.connect(light.set_boost.bind(0.48))
	button.mouse_exited.connect(light.set_boost.bind(0.0))
	var entry := pane.create_tween().set_parallel().set_trans(Tween.TRANS_QUART).set_ease(
		Tween.EASE_OUT
	)
	entry.tween_property(pane, "position", pane.position, 0.42).from(pane.position + Vector2(0, 32))
	entry.tween_property(pane, "modulate:a", 1.0, 0.32).from(0.4)


## Echo the home screen's pointed Play button in each window's own glass.
static func _light_button(button: GlassBox, id: StringName) -> void:
	var colours: Array = Art.PALETTES[id]
	button.border_colour = Art.tint(id)
	button.border_width = 4
	button.box_size.y = 66
	button.polygon_outer = _bevel(0)
	button.polygon_inner = _bevel(4)
	button.layers = [
		{
			"kind": "radial",
			"at": [50, -20],
			"stops": [[colours[1], 0], [colours[2], 79], [colours[3], 100]]
		}
	]
	button.refresh()
	var label := button.get_child(0) as GlassText
	label.font_px = 30
	label.stroke_width = 4
	label.stroke_colour = INK
	label.refresh()
	label.position = ((button.box_size - label.size) * 0.5).round()


static func _bevel(inset: float) -> PackedVector2Array:
	var x := 194.0 - inset * 1.4
	var y := 33.0 - inset
	var points := PackedVector2Array()
	for corner: Vector2 in [
		Vector2(-x, 0),
		Vector2(y - x, -y),
		Vector2(x - y, -y),
		Vector2(x, 0),
		Vector2(x - y, y),
		Vector2(y - x, y)
	]:
		points.append(Vector2(194, 33) + corner)
	return points


## Find the narrowest measure that keeps the same line count. Never split a keyword.
static func _text(on: Control, words: String, y: int, px: int, colour: Color) -> void:
	var label := GlassText.from_rule("stage", ".lbl", words)
	var font := label.font()
	label.free()
	var lines := _wrap(words, font, px, 570)
	for width: int in range(550, 300, -20):
		var narrower := _wrap(words, font, px, width)
		if narrower.size() > lines.size():
			break
		lines = narrower
	var step := px * 1.19
	for i: int in lines.size():
		var top := y + (i - lines.size() * 0.5) * step
		GlassUi.title(on, lines[i], SIZE.x * 0.5, top, px, colour)


static func _wrap(words: String, font: Font, px: int, width: int) -> Array[String]:
	var lines: Array[String] = [""]
	for word: String in words.split(" "):
		var line := (lines[-1] + " " + word).strip_edges()
		if font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= width:
			lines[-1] = line
		else:
			lines.append(word)
	return lines


static func _window(on: Control, tint: Color) -> void:
	var rim := StoneWindow.arch(0, SIZE.x, 136, 0, SIZE.y - 28)
	rim.append(Vector2(SIZE.x - 28, SIZE.y))
	rim.append(Vector2(28, SIZE.y))
	rim.append(rim[0])
	on.draw_colored_polygon(rim, INK.lerp(tint, 0.08))
	on.draw_polyline(rim, INK, 15, true)
	on.draw_polyline(rim, INK.lerp(tint, 0.53), 4, true)
	for x: int in [86, 550]:
		var cut := PackedVector2Array(
			[Vector2(x, 116), Vector2(x + 25, 187), Vector2(x, 258), Vector2(x - 25, 187)]
		)
		on.draw_colored_polygon(cut, INK.lerp(tint, 0.18))
		cut.append(cut[0])
		on.draw_polyline(cut, INK, 4, true)
		on.draw_line(cut[0], cut[2], INK, 3, true)
