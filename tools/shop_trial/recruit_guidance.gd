extends Node2D
## The trial watches RecruitInput. It never owns a press, a drop, or a card.

const Inheritance := preload("res://tools/shop_trial/inheritance.gd")
const Ribbon := preload("res://tools/shop_trial/gift_ribbon.gd")
const NONE := Vector2i(-1, -1)

var reserve_left := false
var _screen: RecruitScreen
var _flow: GameFlow
var _shown := -1
var _move := NONE
var _gift: Ribbon
var _detail: Control
var _rest: Array[Vector2] = []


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
	# Crossing a card's keyword can replace the hover detail without changing the move.
	if _gift != null and not _screen._input._dragging:
		_place_detail()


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


## Stack the two existing panes in the open wood beside the formation. The
## keyword reminders stay in their own column. A toggle restores the exact pose.
func _place_detail() -> void:
	var tip := _screen._tips.tip
	if not tip.visible:
		return
	var card: Control = tip.get_node_or_null("Card")
	if card == null or card == _detail:
		return
	var words := _screen._tips.last_box()
	_detail = card
	_rest = [tip.position, card.position, words.position]
	var table := L1Layout.middle()
	var x := (table.position.x + _screen.slot_xy(0).x) * 0.5
	var source_x := _screen.slot_xy(_move.x).x + _screen.card_box().x * 0.5
	if reserve_left or source_x > table.get_center().x:
		x = table.get_center().x * 2.0 - x
	card.position = Vector2(-card.size.x * 0.5, 0)
	words.position = Vector2(-words.size.x * 0.5, card.size.y + KeywordStyle.GAP)
	var bottom := table.end.y - words.position.y - words.size.y - KeywordStyle.GAP
	tip.position = Vector2(x, minf(_screen.geom("T0") + KeywordStyle.GAP, bottom)).round()


func _clear() -> void:
	if _gift != null:
		remove_child(_gift)
		_gift.queue_free()
		_gift = null
	var tip := _screen._tips.tip
	if is_instance_valid(_detail) and _detail.get_parent() == tip:
		tip.position = _rest[0]
		_detail.position = _rest[1]
		_screen._tips.last_box().position = _rest[2]
	_detail = null
	_move = NONE
