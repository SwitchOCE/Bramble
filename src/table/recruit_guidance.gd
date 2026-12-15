extends Node2D
## The trial watches RecruitInput. It never owns a press, a drop, or a card.

const Inheritance := preload("res://src/table/inheritance.gd")
const Ribbon := preload("res://src/table/gift_ribbon.gd")
const NONE := Vector2i(-1, -1)

var reserve_left := false
var _screen: RecruitScreen
var _flow: GameFlow
var _shown := -1
var _move := NONE
var _gift: Ribbon


func _init(game: GameController) -> void:
	name = "RecruitGuidance"
	_screen = game.recruit
	_flow = game.flow
	_screen.visibility_changed.connect(_clear)


func set_enabled(on: bool) -> void:
	visible = on
	set_process(on)
	_clear()
	if on and _screen.is_visible_in_tree():
		_sync()


func _process(_delta: float) -> void:
	_sync()


func _sync() -> void:
	if _shown != _screen.shown_count():
		_clear()
		_shown = _screen.shown_count()
	var next := _proposal()
	var inspecting := not _screen._input.is_busy()
	if next != _move or (_gift != null and _gift.inspecting != inspecting):
		_clear()
		_move = next
		if next != NONE:
			var card: Dictionary = _screen.state.board[next.x]
			var gift: Dictionary
			if next.x == next.y and card.has("shift_gift"):
				gift = card.shift_gift
			else:
				gift = Inheritance.preview(_flow, next.x, next.y)
			if gift.is_empty() and next.x != next.y:
				gift = Inheritance.incoming(_flow, next.x, next.y)
			if not gift.is_empty():
				_gift = Ribbon.new()
				_gift.inspecting = inspecting
				add_child(_gift)
				_gift.show_gift(_screen, next.x, next.y, gift)


func _proposal() -> Vector2i:
	if (
		not _screen.is_visible_in_tree()
		or _screen.is_discovering()
		or _screen.is_aiming()
		or _screen._compost != null
		or _screen._auras != null
		or _screen._triple.active()
	):
		return NONE
	var input := _screen._input
	if input.is_busy():
		return _carried(input)
	var tips := _screen._tips
	var hot := tips.hot
	if (
		not is_instance_valid(hot)
		or not tips.tip.visible
		or tips._previewing
		or not _screen._hover_allowed()
		or (tips._icon_mark != null and tips._icon_mark.term.get("id") != "mouse_hand_me_down")
	):
		return NONE
	for target: Dictionary in _screen._targets:
		if target["kind"] == "board" and target["node"] == hot:
			var here: int = target["index"]
			return Vector2i(here, here)
	return NONE


func _carried(input: RecruitInput) -> Vector2i:
	if input._press.get("kind") != "board" or input._carry == null:
		return NONE
	var from: int = input._press["index"]
	if not input._dragging:
		return Vector2i(from, from)
	# Step after RecruitInput so the floating card's middle is current.
	if _screen._pointer.x < 0.0:
		return NONE
	var slot := _screen._board.slot_at(input._drop_point(_screen._pointer))
	return Vector2i(from, slot) if slot >= 0 else NONE


func _clear() -> void:
	if _gift != null:
		remove_child(_gift)
		_gift.queue_free()
		_gift = null
	_move = NONE
