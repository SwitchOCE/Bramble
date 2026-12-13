extends Control
## The opening's instructions live on the table. Only the header takes input.

const Guidance := preload("res://tools/shop_trial/recruit_guidance.gd")
const WIDTH := 330.0
const HEADER := 54.0
const PAD := 21.0
const LEAD := Color("0c1216")
const SILVER := Color("82999b")
const MINT := Color("b8ecdd")

var _screen: RecruitScreen
var _hints: Guidance
var _toggle := Button.new()
var _title: Label
var _action: Label
var _watch: Label
var _foot: Label
var _step: Dictionary
var _expanded := true
var _divider := 0.0


func _init(screen: RecruitScreen, hints: Guidance, opening: int, last: int = 0) -> void:
	name = "ScenarioGuide"
	_screen = screen
	_hints = hints
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Check overlap after the hover detail has taken its final position.
	process_priority = 1
	var center := (L1Layout.middle().position.x + screen.slot_xy(0).x) / 2.0
	position = Vector2(center - WIDTH / 2.0, screen.slot_xy(0).y).round()
	var words := "Turns %d–%d" % [opening, last] if last > opening else "Turn %d guide" % opening
	var heading := GlassUi.text_at(self, words, Vector2(PAD, 11), 25, MINT)
	heading.stroke_width = 2
	_toggle.name = "Toggle"
	_toggle.size = Vector2(WIDTH, HEADER)
	_toggle.focus_mode = Control.FOCUS_NONE
	_toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_toggle.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var blank := StyleBoxEmpty.new()
	blank.content_margin_right = 47
	for style: String in ["normal", "hover", "pressed", "hover_pressed"]:
		_toggle.add_theme_stylebox_override(style, blank)
	_toggle.add_theme_font_override("font", GlassPieces.body_font(700))
	_toggle.add_theme_font_size_override("font_size", 22)
	_toggle.add_theme_color_override("font_color", MINT)
	_toggle.add_theme_color_override("font_hover_color", Color.WHITE)
	_toggle.pressed.connect(_flip)
	_toggle.mouse_entered.connect(queue_redraw)
	_toggle.mouse_exited.connect(queue_redraw)
	add_child(_toggle)
	_title = _line("Title", GlassPieces.display_font(800), 30, Color("ffda94"))
	_action = _line("Action", GlassPieces.body_font(700, true), 25, Color("fff4de"))
	_watch = _line("Watch", GlassPieces.body_font(400, true), 24, Color("e4e7db"))
	_foot = _line("Foot", GlassPieces.body_font(700), 21, MINT)


func _line(key: String, font: Font, px: int, ink: Color) -> Label:
	var line := Label.new()
	line.name = key
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_override("font", font)
	line.add_theme_font_size_override("font_size", px)
	line.add_theme_color_override("font_color", ink)
	line.add_theme_constant_override("line_spacing", 4)
	line.size.x = WIDTH - 2.0 * PAD
	add_child(line)
	return line


func refresh(step: Dictionary) -> void:
	_hints.reserve_left = _expanded and not step.is_empty()
	set_process(not step.is_empty())
	if step.is_empty():
		hide()
		return
	if step != _step:
		_step = step
		_layout()
	_sync_visibility()


func _flip() -> void:
	_expanded = not _expanded
	_hints.reserve_left = _expanded
	_layout()


func _layout() -> void:
	_toggle.text = "Hide" if _expanded else "Show"
	var y := HEADER + 13.0
	y = _place(_title, str(_step["title"]), y)
	y = _place(_action, str(_step["action"]), y + 10.0)
	_divider = y + 19.0
	y = _place(_watch, str(_step["watch"]), _divider + 19.0)
	if _step.get("foot", "") != "":
		y = _place(_foot, str(_step["foot"]), y + 21.0)
	else:
		_foot.hide()
	size = Vector2(WIDTH, y + PAD if _expanded else HEADER)
	queue_redraw()


func _place(line: Label, words: String, y: float) -> float:
	line.visible = _expanded
	line.position = Vector2(PAD, y)
	line.text = words
	line.size.y = line.get_minimum_size().y
	return y + line.size.y


func _process(_delta: float) -> void:
	if _screen.is_visible_in_tree():
		_sync_visibility()


func _sync_visibility() -> void:
	visible = not (
		_screen.is_discovering()
		or _screen.is_aiming()
		or _screen._compost != null
		or _screen._auras != null
		or _under_detail()
	)
	_toggle.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE if _screen._input.is_busy() else Control.MOUSE_FILTER_STOP
	)


func _under_detail() -> bool:
	var tip := _screen._tips.tip
	if tip.visible:
		for child: Node in tip.get_children():
			var pane := child as Control
			if pane == null:
				continue
			var bounds := Rect2(tip.position + pane.position, pane.size * pane.scale)
			if get_rect().intersects(bounds):
				return true
	return false


func _draw() -> void:
	var h := size.y
	var w := size.x
	var frame := PackedVector2Array(
		[
			Vector2(14, 0),
			Vector2(w - 14, 0),
			Vector2(w, 14),
			Vector2(w, h - 14),
			Vector2(w - 14, h),
			Vector2(14, h),
			Vector2(0, h - 14),
			Vector2(0, 14),
		]
	)
	var high := Color("263b40")
	var low := Color("181d24")
	draw_polygon(frame, PackedColorArray([high, high, high, low, low, low, low, high]))
	var cap := Color("296064") if _toggle.is_hovered() else Color("20484f")
	var base := Color("162b35")
	var rim := frame.duplicate()
	for i: int in range(3, 7):
		rim[i].y -= h - HEADER
	draw_polygon(rim, PackedColorArray([cap, cap, cap, base, base, base, base, cap]))
	rim.append(rim[0])
	draw_polyline(rim, LEAD, 4.0, true)
	frame.append(frame[0])
	draw_polyline(frame, Color("070707aa"), 10.0, true)
	draw_polyline(frame, SILVER, 5.0, true)
	draw_polyline(frame, LEAD, 3.0, true)
	var point := Vector2(w - 29, HEADER / 2.0)
	var dy := 4.0 if _expanded else -4.0
	draw_polyline(
		PackedVector2Array(
			[
				point + Vector2(-8, dy),
				point - Vector2(0, dy),
				point + Vector2(8, dy),
			]
		),
		MINT,
		2.5,
		true
	)
	if _expanded:
		draw_line(Vector2(PAD, _divider), Vector2(w - PAD, _divider), Color("587175"), 1.5)
		draw_set_transform(Vector2(w / 2.0, _divider), PI / 4.0)
		draw_rect(Rect2(-6, -6, 12, 12), LEAD)
		draw_rect(Rect2(-4, -4, 8, 8), Color("71b8ab"))
