extends Control
## Two small cuts of lit glass on the lead, and one matching caption on the
## bare oak. The screen still owns every hover, card, press and drop.

const Links := preload("res://tools/shop_trial/grove_links_rules.gd")
const Guidance := preload("res://tools/shop_trial/recruit_guidance.gd")
const LEAD := Color("0b2019")
const GLASS := Color("68d8a0")
const LIGHT := Color("cdffce")

var _screen: RecruitScreen
var _flow: GameFlow
var _guide: Guidance
var _focus: Control
var _drop := -1
var _shown := -1
var _cue: Dictionary
var _title: GlassText
var _detail: GlassText
var _gem: Vector2
var _fade: Tween


func _init(game: GameController, guide: Guidance) -> void:
	name = "GroveLinks"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen = game.recruit
	_flow = game.flow
	_guide = guide
	# Read the final drop point after the card floats. The gift thread takes priority.
	process_priority = 1
	z_index = RecruitInput.CARRIED_Z - 1
	_screen.visibility_changed.connect(_clear)
	var board_edge := _screen.slot_xy(GlassScreen.FRONT_SLOTS - 1).x + _screen.card_box().x
	var center := (board_edge + L1Layout.middle().end.x) * 0.5
	_gem = Vector2(center, _screen.slot_xy(0).y + _screen.card_box().y * 0.65).round()
	_title = GlassUi.title(self, "", center, _gem.y + 14, 27, LIGHT)
	_detail = GlassUi.title(self, "", center, _gem.y + 49, 24, Color("f5ebd3"))
	_detail.family = "body"
	_detail.weight = 500
	hide()


func set_enabled(on: bool) -> void:
	set_process(on)
	_clear()


func _clear() -> void:
	_focus = null
	_cue.clear()
	hide()


func _process(_delta: float) -> void:
	if not _screen.is_visible_in_tree():
		return
	if (
		_screen.is_discovering()
		or _screen.is_aiming()
		or _screen._compost != null
		or _screen._auras != null
		or _screen._tips._previewing
		or _guide._gift != null
	):
		_clear()
		return
	var input := _screen._input
	var focus := _screen._tips.hot
	var drop := -1
	if input._dragging and input._carry != null:
		focus = input._carry.node
		drop = _screen._board.slot_at(input._drop_point(_screen._pointer))
		if drop < 0 or _screen._pointer.x < 0:
			_clear()
			return
	elif not _screen._hover_allowed() or _screen._tips._icon_mark != null:
		_clear()
		return
	if not is_instance_valid(focus) or not focus is GlassCard:
		_clear()
		return
	if _focus == focus and _drop == drop and _shown == _screen.shown_count():
		return
	_focus = focus
	_drop = drop
	_shown = _screen.shown_count()
	_cue = {}
	for target: Dictionary in _screen._targets:
		if target.get("node") == focus and (target.kind == "shop" or drop >= 0):
			var zone: String = target.kind
			var index: int = target.index
			_cue = Links.preview(_flow, _screen.state, zone, index, drop)
			break
	visible = not _cue.is_empty()
	if visible:
		_show_cue()


func _show_cue() -> void:
	_title.words = _cue.title
	_detail.words = _cue.detail
	for label: GlassText in [_title, _detail]:
		label.stroke_width = 5.0
		label.stroke_colour = Color("140f0c")
		label.refresh()
		label.position.x = roundf(_gem.x - label.size.x * 0.5)
	queue_redraw()
	if _fade != null:
		_fade.kill()
	modulate.a = 0.0
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", 1.0, 0.14)


func _draw() -> void:
	if _cue.is_empty():
		return
	var box := _screen.card_box()
	for slot: int in _cue.slots:
		var center := _screen.slot_xy(slot) + box * 0.5
		for side: float in [-1.0, 1.0]:
			# Leave the shoulders clear for the price and the Guard post shield.
			var at := center + Vector2(side * box.x * 0.5, 12)
			var end := Vector2(0, 41)
			draw_line(at - end, at + end, Color(GLASS, 0.2), 15, true)
			draw_line(at - end, at + end, LEAD, 7, true)
			draw_line(at - end, at + end, GLASS, 4, true)
			_jewel(at)
	for side: float in [-1.0, 1.0]:
		draw_line(_gem, _gem + Vector2(side * 68, 0), Color(GLASS, 0.64), 2.0, true)
	_jewel(_gem)


func _jewel(at: Vector2) -> void:
	var diamond := PackedVector2Array(
		[at + Vector2(0, -13), at + Vector2(8, 0), at + Vector2(0, 13), at - Vector2(8, 0)]
	)
	draw_polygon(diamond, PackedColorArray([LIGHT, GLASS, Color("277857"), LIGHT]))
	diamond.append(diamond[0])
	draw_polyline(diamond, LEAD, 3.0, true)
	draw_line(diamond[0] + Vector2(0, 4), diamond[2] - Vector2(0, 4), LIGHT, 2.0, true)
