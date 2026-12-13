extends Control
## Compare Graft's two living offers. The shop and the real drop test still
## belong to RecruitInput. Neither hovering nor aiming makes a session unit.

const Graft := preload("res://tools/shop_trial/grove_graft.gd")
const LEAD := Color("18192b")
const GOLD := Color("ffdc8b")
const MINT := Color("bcf7a4")
const IVORY := Color("f5ebd3")

var _game: GameController
var _screen: RecruitScreen
var _centers: Array[float]
var _middle: float
var _boxes: Array[Rect2] = []
var _shown := -1
var _aim := false
var _keep := -1


func _init(game: GameController) -> void:
	name = "GraftPreview"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game = game
	_screen = game.recruit
	process_priority = 1
	z_index = RecruitInput.CARRIED_Z - 1
	var edge := _screen.slot_xy(GlassScreen.FRONT_SLOTS - 1).x + _screen.card_box().x
	_centers = [
		(L1Layout.middle().position.x + _screen.slot_xy(0).x) * 0.5,
		(edge + L1Layout.middle().end.x) * 0.5,
	]
	_middle = (L1Layout.number("room.wall.h") + _screen.geom("sill")) * 0.5
	hide()


func _process(_delta: float) -> void:
	if (
		not _screen.is_visible_in_tree()
		or _screen.is_discovering()
		or _screen._compost != null
		or _screen._auras != null
		or not _focused()
		or not CoreUtil.to_bool(_game.get("guidance"))
	):
		hide()
		return
	var input := _screen._input
	var aim: bool = input.is_aiming() or (input._dragging and input._press.kind == "hand")
	var pair := Graft.targets(_game.flow.human())
	var keep := -1
	if aim:
		var at := input._drop_point(_screen._pointer)
		keep = pair.find(input._target_value_at(at, "shop"))
		# While clicking to choose, the usual unit tooltip would hide the other offer.
		if input.is_aiming() and _screen._tips.tip.visible:
			if keep < 0:
				hide()
				return
			_screen._tips.hide()
	if visible and _shown == _screen.shown_count() and _keep == keep and _aim == aim:
		return
	_shown = _screen.shown_count()
	_keep = keep
	_aim = aim
	_present(pair)
	show()


func _focused() -> bool:
	var input := _screen._input
	if input.is_aiming():
		var want: Dictionary = input._aim.want
		return want.type == "play" and _screen.state.hand[want.hand].id == Graft.ID
	if input._carry != null:
		return input._press.card.id == Graft.ID
	var tips := _screen._tips
	if not tips.tip.visible or not tips.hot is GlassSpell:
		return false
	for target: Dictionary in _screen._targets:
		if target.get("node") == tips.hot and target.card.id == Graft.ID:
			_place_tip(tips.tip)
			return true
	return false


## The regular spell hover covers the first two offers. Stack the same art and
## text on the oak vacated by the rematch while reading a card.
func _place_tip(tip: Control) -> void:
	var art := tip.get_node("Card") as Control
	var words := tip.get_node("Words") as Control
	var height := _screen.geom("sill") - L1Layout.number("room.wall.h")
	var gap := 12.0
	var scale_art := minf(1.0, (height - words.size.y - gap - 24) / art.size.y)
	art.scale = Vector2.ONE * scale_art
	var picture := art.size * scale_art
	tip.position = Vector2(_centers[0], _middle - (picture.y + gap + words.size.y) * 0.5).round()
	art.position = Vector2(-picture.x * 0.5, 0).round()
	words.position = Vector2(-words.size.x * 0.5, picture.y + gap).round()


func _present(pair: Array[int]) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_boxes.clear()
	queue_redraw()
	if pair.is_empty():
		_caption(1, -52, "Needs 2 shop units", 28, GOLD)
		_caption(1, -12, "Refresh before casting.", 24, IVORY)
		return
	var marks: Array = RecruitDuplicates.marks(_screen.state).shop
	var shop: Array = _screen.state.shop_units
	for i: int in 2:
		var index := pair[i]
		_boxes.append(_screen.node_for("shop", index).get_rect())
		var keep: Dictionary = shop[index]
		var other: Dictionary = shop[pair[1 - i]]
		var triple: bool = marks[index] == RecruitDuplicates.Mark.TRIPLE
		if _aim:
			_option(i, keep, other, triple)
		else:
			var y := -165 + i * 144
			_caption(1, y, str(keep.name), 28, IVORY)
			var value := "Triple  ·  " + _bonus(other) if triple else _combined(keep, other)
			_caption(1, y + 38, value, 34, MINT)
	if not _aim:
		_caption(1, -71, "or", 22, GOLD)
		_caption(1, 88, "Before other effects.", 22, IVORY)
		_caption(1, 122, "Both leave the shop.", 24, GOLD)


func _option(i: int, keep: Dictionary, other: Dictionary, triple: bool) -> void:
	if _keep >= 0 and _keep != i:
		_caption(i, -77, str(keep.name), 26, IVORY)
		_caption(i, -40, _bonus(keep) + " only", 29, GOLD)
		_caption(i, 5, "Both leave the shop.", 24, IVORY)
		return
	# Display the printed ability of the chosen identity. A third copy merges
	# other bonuses too, so quote only Graft's own contribution in that case.
	var card := keep.duplicate()
	var result := _combined(keep, other)
	if triple:
		card = ViewAdapter.printed_unit(_game.flow.content, str(keep.id), true)
		result = "Triple"
	var kind := GlassParts.unit_types(card)
	card.kind_line = kind if triple else "%s  ·  Graft %s" % [kind, _bonus(other)]
	var pane := GlassParts.tip_text(card, false, PackedStringArray(), _screen._display_table())
	var fit := minf(1.0, 388.0 / pane.size.y)
	pane.scale = Vector2.ONE * fit
	pane.position = Vector2(_centers[i] - pane.size.x * fit / 2, _middle - 124).round()
	add_child(pane)
	var action := "Keep" if _keep == i else "Left" if i == 0 else "Right"
	var tint := MINT if _keep == i else GOLD
	_caption(i, -213, "%s  ·  %s" % [action, result], 34, tint)
	_caption(
		i, -163, "Graft adds " + _bonus(other) if triple else "Before other effects.", 22, IVORY
	)


func _combined(keep: Dictionary, other: Dictionary) -> String:
	return "%d/%d" % [keep.base_attack + other.base_attack, keep.base_health + other.base_health]


func _bonus(card: Dictionary) -> String:
	return "+%d/+%d" % [card.base_attack, card.base_health]


func _caption(side: int, y: float, words: String, px: int, tint: Color) -> void:
	var x := _centers[side]
	var label := GlassUi.title(self, words, x, _middle + y, px, tint)
	label.stroke_width = 5
	label.stroke_colour = Color("140f0c")
	label.scale = Vector2.ONE * minf(1.0, 360.0 / label.size.x)
	label.position.x = roundf(x - label.size.x * label.scale.x * 0.5)
	label.refresh()


func _draw() -> void:
	for i: int in _boxes.size():
		var box := _boxes[i]
		var tint := MINT if _keep == i else GOLD
		for side: float in [-1.0, 1.0]:
			var at := box.get_center() + Vector2(box.size.x * 0.5 * side, 0)
			var end := Vector2(0, 50)
			draw_line(at - end, at + end, Color(tint, 0.22), 18, true)
			draw_line(at - end, at + end, LEAD, 9, true)
			draw_line(at - end, at + end, tint, 5, true)
			var leaf := PackedVector2Array(
				[at - Vector2(0, 18), at + Vector2(10, 0), at + Vector2(0, 18), at - Vector2(10, 0)]
			)
			draw_polygon(leaf, PackedColorArray([IVORY, tint, tint.darkened(0.4), tint]))
			leaf.append(leaf[0])
			draw_polyline(leaf, LEAD, 3.0, true)
