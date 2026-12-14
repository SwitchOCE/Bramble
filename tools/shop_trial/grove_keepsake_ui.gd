extends Control
## The offer sits over the whole controller, including its history button. Once picked,
## the Keepsake lives with the recruit screen so it leaves with the rest of the shop.

const Practice := preload("res://tools/shop_trial/practice_flow.gd")
const Keepsakes := preload("res://tools/shop_trial/grove_keepsakes.gd")
const Choice := preload("res://tools/shop_trial/grove_keepsake_view.gd")
const RibbonView := preload("res://tools/shop_trial/grove_ribbon_view.gd")

var opening_notice := ""
var guidance := true
var _game: GameController
var _flow: Practice
var _screen: RecruitScreen
var _choice: Choice
var _badge: Control
var _tip: GlassBox
var _progress := ""
var _example := ""
var _hoppers: Dictionary[int, L1CardFace] = {}
var _open_slots: Array[int] = []
var _ribbon: RibbonView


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
	var example := _standard_example() if id == Keepsakes.STANDARD else ""
	if id == Keepsakes.RIBBON:
		if _ribbon == null:
			_ribbon = RibbonView.new(self, _screen, _flow)
		example = _ribbon.refresh()
	if _progress != now or _example != example:
		_progress = now
		_example = example
		_make_tip(id)
	_update_hover()


func _open(offers: Array[StringName]) -> void:
	opening_notice = str(_screen.state.get("message", ""))
	_clear_hover()
	# These medallions read clicks before GUI dispatch, even behind a modal.
	_screen._counters.set_process_input(false)
	_choice = Choice.new(offers, _standard_example() if Keepsakes.STANDARD in offers else "")
	_choice.z_index = 100
	_choice.chosen.connect(_pick)
	_choice.gui_input.connect(_inspect)
	_choice.mouse_exited.connect(_clear_hover)
	_game.add_child(_choice)


func _inspect(event: InputEvent) -> void:
	# While looking at the board, pass only hover to the normal card reader.
	var motion := event as InputEventMouseMotion
	if motion != null and _choice.viewing_board():
		if _choice.preview_at(motion.position):
			_clear_hover()
			return
		_screen._pointer = motion.position
		_screen._tips.hover(motion.position)
		# Leave the two medallions and return button clear even for the lowest seats.
		var hot := _screen._tips.hot
		if is_instance_valid(hot) and hot.name.begins_with("LeaderPortrait_"):
			var plate := _screen._tips.tip
			plate.position.y = roundf(_screen.slot_xy(0).y)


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
	_tip = Choice.description(id, _example, _progress)
	var top := size.y - _tip.size.y * _tip.scale.y
	_tip.position = Vector2(L1Layout.number("panel.x") - position.x, top).round()
	add_child(_tip)


## Compare two possible first deaths. Neither death order nor the reservist's
## destination is known yet. Read the hand order already shown by Second Shift.
func _standard_example() -> String:
	var me := _flow.human()
	var high: Unit = null
	var low: Unit = null
	for unit: Unit in me.board_units():
		if high == null or _own(unit) > _own(high):
			high = unit
		if low == null or _own(unit) < _own(low):
			low = unit
	if high == null:
		return "A summon or reservist can take the marked slot."
	var loan := "%d from %s" % [_own(high), high.def.name]
	if _own(low) < _own(high):
		loan += " or %d from %s" % [_own(low), low.def.name]
	var borrower := "a summon or reservist"
	if _screen.state.has("shift_next"):
		for i: int in me.hand.size():
			var held: Dictionary = _screen.state["hand"][i]
			if held.get("shift_order") == 1:
				var next := me.hand[i]
				borrower = next.def.name
				loan += " in place of its %d Attack" % _own(next)
				break
	return (
		"With starting stats, %s could borrow %s. " % [borrower, loan]
		+ "The loan uses the fallen ally’s own Attack at death."
	)


## Project only the recruit bonuses which survive into combat. Auras and Renown
## may change the number on a card, but the loan replaces its own Attack.
static func _own(unit: Unit) -> int:
	var stats := unit.stats.duplicate_block()
	stats.end_turn()
	return stats.own_attack()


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
	if _ribbon != null:
		_ribbon.sync(visible and guidance and _screen.is_visible_in_tree())
	for slot: int in _hoppers:
		_hoppers[slot].visible = guidance and _tip.visible and slot in _open_slots
