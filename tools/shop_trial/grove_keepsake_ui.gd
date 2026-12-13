extends Control
## The offer sits over the whole controller, including its history button. Once picked,
## the Keepsake lives with the recruit screen so it leaves with the rest of the shop.

const Practice := preload("res://tools/shop_trial/practice_flow.gd")
const Keepsakes := preload("res://tools/shop_trial/grove_keepsakes.gd")
const Choice := preload("res://tools/shop_trial/grove_keepsake_view.gd")

var opening_notice := ""
var guidance := true
var _game: GameController
var _flow: Practice
var _screen: RecruitScreen
var _choice: Choice
var _badge: Control
var _tip: GlassBox
var _progress := ""
var _hoppers: Dictionary[int, L1CardFace] = {}
var _open_slots: Array[int] = []


func _init(game: GameController) -> void:
	name = "Keepsake"
	_game = game
	_flow = game.flow as Practice
	_screen = game.recruit
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func _ready() -> void:
	set_process(false)


func refresh() -> void:
	var offers := _flow.keepsake_offers()
	if not offers.is_empty():
		if _choice == null:
			_open(offers)
		return
	if _choice != null:
		opening_notice = ""
		_clear_hover()
		_screen._counters.set_process_input(true)
		_choice.hide()
		_choice.queue_free()
		_choice = null
	var id := Keepsakes.chosen(_flow.human())
	if id == &"":
		return
	if _badge == null:
		_badge = Choice.badge(id)
		add_child(_badge)
		size = _badge.size
		var history := L1Layout.rect("right.past_boards")
		var y := (L1Layout.rect("right.auras").end.y + history.position.y) * 0.5
		position = (Vector2(history.get_center().x, y) - size * 0.5).round()
		set_process(true)
	if id == Keepsakes.HORN:
		_open_slots = Practice.Choice.horn_slots(_flow.session, _flow.human())
		for slot: int in _open_slots:
			if not _hoppers.has(slot):
				_hopper(slot)
	var now := Keepsakes.progress(_flow.human())
	if _progress != now:
		_progress = now
		_make_tip(id)
	_update_hover()


func _open(offers: Array[StringName]) -> void:
	opening_notice = str(_screen.state.get("message", ""))
	_clear_hover()
	# These medallions read clicks before GUI dispatch, even behind a modal.
	_screen._counters.set_process_input(false)
	_choice = Choice.new(offers)
	_choice.z_index = 100
	_choice.chosen.connect(_pick)
	_choice.gui_input.connect(_inspect)
	_choice.mouse_exited.connect(_clear_hover)
	_game.add_child(_choice)


func _inspect(event: InputEvent) -> void:
	# While looking at the board, pass only hover to the normal card reader.
	var motion := event as InputEventMouseMotion
	if motion != null and _choice.viewing_board():
		_screen._pointer = motion.position
		_screen._tips.hover(motion.position)


func _clear_hover() -> void:
	_screen.forget_pointer()
	_screen._tips.hide()


func _pick(id: StringName) -> void:
	_game.request({"type": "keepsake", "id": id})


func autoplay_pick() -> bool:
	if _choice == null:
		return false
	_pick(_flow.auto_keepsake())
	return true


func _make_tip(id: StringName) -> void:
	if _tip != null:
		_tip.hide()
		_tip.queue_free()
	var card := Keepsakes.info(id)
	card["kind_line"] = "Keepsake"
	var earned := GlassParts.SOURCE_MARK + _progress + " this run"
	_tip = GlassParts.tip_text(card, false, PackedStringArray([card["detail"], earned]))
	# Use the whole Auras column for the small print. Keep the formation uncovered.
	_tip.scale = Vector2.ONE * (L1Layout.number("panel.w") / _tip.size.x)
	var top := size.y - _tip.size.y * _tip.scale.y
	_tip.position = Vector2(L1Layout.number("panel.x") - position.x, top).round()
	add_child(_tip)


func _process(_delta: float) -> void:
	_update_hover()


## Smaller, numberless glass marks the spaces a Guard could fill if attacked first.
## These faces never enter the screen's targets, card keeper or drop handling.
func _hopper(slot: int) -> void:
	var face := L1CardFace.new()
	var box := _screen.card_box()
	face.build(box * 0.75, GlassPieces.art(CardArt.of(_flow.content, "hopper")))
	face.position = (_screen.slot_xy(slot) + (box - face.size) * 0.5 - position).round()
	face.self_modulate.a = 0.48
	var rim := Line2D.new()
	rim.points = L1CardFace.unit_outline(face.size)
	rim.closed = true
	rim.width = 2.5
	rim.antialiased = true
	rim.default_color = Color(Choice.Art.tint(Keepsakes.HORN), 0.70)
	face.add_child(rim)
	add_child(face)
	_hoppers[slot] = face


func _update_hover() -> void:
	visible = not _screen.is_discovering() and _screen._auras == null and _screen._compost == null
	_tip.visible = visible and _screen._hover_allowed() and get_rect().has_point(_screen._pointer)
	for slot: int in _hoppers:
		_hoppers[slot].visible = guidance and _tip.visible and slot in _open_slots
