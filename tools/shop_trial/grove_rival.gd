extends Control
## Only look back. The next pairing identifies a seat, never a board.

const Practice := preload("res://tools/shop_trial/practice_flow.gd")
const COPPER := Color("f2a77e")
const GOLD := Color("ffdb91")
const INK := Color("17191bf5")

var guidance := true
var _game: GameController
var _screen: RecruitScreen
var _flow: Practice
var _turn := -1
var _index := -1
var _lit := false
var _pressed := false


func _init(game: GameController) -> void:
	name = "Rematch"
	_game = game
	_screen = game.recruit
	_flow = game.flow as Practice
	size = Vector2(348, 166)
	var x := (L1Layout.middle().position.x + _screen.slot_xy(0).x) * 0.5
	var y := (_screen.slot_xy(0).y + _screen.slot_xy(4).y + _screen.card_box().y) * 0.5
	position = (Vector2(x, y) - size * 0.5).round()
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_entered.connect(_highlight.bind(true))
	mouse_exited.connect(_highlight.bind(false))
	hide()


## Byes and ghosts have no real seat to match. Keep the most recent meeting,
## even when a retry has replaced the rest of the original game.
static func last_meeting(fights: Array, boards: Array, seat: int, turn: int) -> int:
	if seat < 0 or seat == GameFlow.HUMAN:
		return -1
	var prior := 0
	for fight: Dictionary in fights:
		var pair: Array = fight["players"]
		if GameFlow.HUMAN not in pair or seat not in pair:
			continue
		var played := CoreUtil.to_int(fight["round"])
		if played < turn and played > prior:
			prior = played
	if prior > 0:
		for i: int in boards.size():
			if boards[i]["turn"] == prior:
				return i
	return -1


func _process(_delta: float) -> void:
	var session := _flow.session
	if _turn != session.round_number:
		_turn = session.round_number
		var seat := session.opponent_of(GameFlow.HUMAN)
		_index = last_meeting(session.fights, _game._past_boards, seat, _turn)
		if _index >= 0:
			_fill(seat, CoreUtil.to_int(_game._past_boards[_index]["turn"]))
	visible = _available()


func _available() -> bool:
	return (
		_index >= 0
		and guidance
		and _game.phase == GameController.Phase.RECRUIT
		and _flow.keepsake_offers().is_empty()
		and not _screen.is_discovering()
		and not _screen.is_aiming()
		and _screen._compost == null
		and _screen._hover_allowed()
		and not _screen._tips.tip.visible
		and not _screen._tips._previewing
		and not _screen._triple.active()
	)


func _fill(seat: int, prior: int) -> void:
	for node: Node in get_children():
		remove_child(node)
		node.queue_free()
	GlassUi.portrait(self, _flow.portrait_of(seat), Vector2(15, 18), 78, false)
	var swords := L1ColumnArt.icon(RecruitColumns.SWORDS, COPPER, 28, 2.3)
	swords.position = Vector2(104, 9)
	add_child(swords)
	GlassUi.text_at(self, "Rematch", Vector2(136, 8), 23, COPPER)
	var title := GlassUi.text_at(self, _flow.name_of(seat), Vector2(106, 38), 27)
	while title.size.x > 232 and title.font_px > 19:
		title.font_px -= 1
		title.refresh()
	var outcome := str(_flow.outcomes.get(prior, ""))
	GlassUi.text_at(self, outcome, Vector2(106, 74), 23, GlassUi.MUTED)
	var link := GlassUi.title(self, "Review turn %d" % prior, 192, 121, 25, GOLD)
	var clock := L1ColumnArt.icon(L1ColumnArt.HISTORY, GOLD, 30, 2)
	clock.position = Vector2(link.position.x - 38, 121)
	add_child(clock)
	for child: Control in get_children():
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_highlight(false)


func _highlight(on: bool) -> void:
	_lit = on
	if not on:
		_pressed = false
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if click.pressed:
		_pressed = _available()
	elif _pressed and Rect2(Vector2.ZERO, size).has_point(click.position) and _available():
		_highlight(false)
		_screen.forget_pointer()
		_game._open_past_boards()
		if _game.phase == GameController.Phase.PAST_BOARDS:
			_game._show_past_board(_index)


func _draw() -> void:
	var border := PackedVector2Array(
		[
			Vector2(0, 17),
			Vector2(17, 0),
			Vector2(331, 0),
			Vector2(348, 17),
			Vector2(348, 149),
			Vector2(331, 166),
			Vector2(17, 166),
			Vector2(0, 149)
		]
	)
	draw_colored_polygon(border, INK)
	var button := PackedVector2Array([Vector2(0, 111), Vector2(348, 111)])
	button.append_array(border.slice(4))
	draw_colored_polygon(button, Color("694635") if _lit else Color("403127"))
	draw_line(Vector2(1, 111), Vector2(347, 111), Color("926d49"), 2)
	border.append(border[0])
	draw_polyline(border, Color("0e0d0a"), 7, true)
	draw_polyline(border, GOLD if _lit else Color("927251"), 2, true)
