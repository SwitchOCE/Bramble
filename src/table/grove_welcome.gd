extends Control
## The first shop only. Follow either a direct purchase or a buy into hand.
## The table stays live, and pointing at a card always gives it the space.

enum Step { BUY, PLACE, HELD, MORE, FIGHT, SHARPEN }

const ShopCast := preload("res://src/table/grove_shop_cast.gd")
const WORDS := [
	["Buy a unit", "Drag it from the shop", "to an empty slot."],
	["Place a unit", "Drag it from your hand", "to an empty slot."],
	["Another unit in hand", "Drag it to an empty slot.", "Click the swords to fight."],
	["Buy another unit?", "Unspent gold carries over.", "Click the swords to fight."],
	["When you’re ready", "Click the swords to fight.", "The loser takes damage."],
	["Cast Sharpen", "Drag it from your hand", "onto a unit on the board."],
]
const GOLD := Color("ffdb91")
const LEAD := Color("1b120d")

var guidance := true
var _game: GameController
var _screen: RecruitScreen
var _step := -1
var _shown := -1


func _init(game: GameController) -> void:
	name = "FirstShop"
	_game = game
	_screen = game.recruit
	mouse_filter = MOUSE_FILTER_IGNORE
	var edge := _screen.slot_xy(GlassScreen.FRONT_SLOTS - 1).x + _screen.card_box().x
	position = Vector2(edge, _screen.slot_xy(0).y + _screen.card_box().y * 0.65).round()
	size = Vector2(L1Layout.middle().end.x - edge, 134)
	hide()


func _process(_delta: float) -> void:
	if _shown != _screen.shown_count():
		_shown = _screen.shown_count()
		var step := _current()
		if step != _step:
			_step = step
			_fill()
	visible = (
		guidance
		and not _game.autoplay
		and _game.phase == GameController.Phase.RECRUIT
		and not _screen.is_discovering()
		and not _screen.is_aiming()
		and _screen._compost == null
		and _screen._hover_allowed()
		and not _screen._tips.tip.visible
		and not _screen._tips._previewing
		and not _screen._triple.active()
	)


func _current() -> Step:
	var empty := _game.flow.human().board_count() == 0
	var buy := false
	var place := false
	for action: Dictionary in _screen.state["legal_actions"]:
		if action.type == "play" and action.target >= 0:
			if _screen.state.hand[action.hand].id == ShopCast.SHARPEN:
				return Step.SHARPEN
		if action.type == "play" and action.slot >= 0 and not action.has("swap"):
			if empty:
				return Step.PLACE
			# A ready reservist can already fight from hand.
			var held: Dictionary = _screen.state["hand"][action.hand]
			var order: int = held.get("shift_order", 0)
			if order == 0 or order > _screen.state["shift_ready"]:
				place = true
		if action.type == "buy" and not action.spell and action.has("slot"):
			buy = true
	if place:
		return Step.HELD
	if not buy:
		return Step.FIGHT
	return Step.BUY if empty else Step.MORE


func _fill() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var center := size.x * 0.5
	for i: int in 3:
		var line: String = WORDS[_step][i]
		var top: int = [14, 56, 88][i]
		var label := GlassUi.title(self, line, center, top, 31, GOLD)
		if i > 0:
			label.family = "body"
			label.weight = 500
			label.font_px = 26
			label.colour = Color("f5ebd3")
		label.stroke_width = 5
		label.stroke_colour = LEAD
		label.refresh()
		label.position.x = roundf(center - label.size.x * 0.5)


func _draw() -> void:
	var center := Vector2(size.x * 0.5, 0)
	var end := Vector2(76, 0)
	draw_line(center - end, center + end, LEAD, 5, true)
	draw_line(center - end, center + end, Color("b6915a"), 2, true)
	var leaf := PackedVector2Array(
		[
			center + Vector2(-20, 0),
			center - Vector2(5, 9),
			center + Vector2(20, 0),
			center + Vector2(5, 9)
		]
	)
	draw_polygon(leaf, PackedColorArray([GOLD, Color("efa944"), GOLD, Color("a35b21")]))
	leaf.append(leaf[0])
	draw_polyline(leaf, LEAD, 3, true)
	draw_line(leaf[0], leaf[2], LEAD, 2, true)
