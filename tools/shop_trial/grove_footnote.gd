extends Control
## A matching piece of amber on the caption and on both sides of the card.

const LEAD := Color("261c15")
const GOLD := Color("ffcc78")
const LIGHT := Color("fff1bf")

var _screen: FightScreen
var _center: Vector2
var _gem: Vector2


func _init(screen: FightScreen, at: Vector2, title: String, detail: String) -> void:
	name = "Footnote"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen = screen
	_center = at
	size = screen._stage.size
	var left := screen.unit_xy(0, 0).x
	var margin := (L1Layout.middle().position.x + left) * 0.5
	var x := margin if at.x <= size.x * 0.5 else size.x - margin
	_gem = Vector2(x, at.y - 44).round()
	_line(title, at.y - 27, 28, GOLD)
	_line(detail, at.y + 8, 24, Color("f5ebd3"))
	_process(0.0)


func _line(words: String, y: float, px: int, colour: Color) -> void:
	var label := GlassUi.title(self, words, _gem.x, y, px, colour)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.stroke_width = 5
	label.stroke_colour = Color("140f0c")
	label.refresh()
	while label.size.x > 346 and label.font_px > 18:
		label.font_px -= 1
		label.refresh()
	label.position.x = roundf(_gem.x - label.size.x * 0.5)


func _process(_delta: float) -> void:
	visible = (
		not _screen.show_leaderboard
		and _screen._compost == null
		and not _screen._tips.tip.visible
		and not _screen._tips._previewing
	)


func _draw() -> void:
	var rail := Vector2(0, 39)
	var arm := Vector2(70, 0)
	draw_line(_gem - arm, _gem + arm, Color(GOLD, 0.7), 2, true)
	_jewel(_gem)
	for direction: float in [-1.0, 1.0]:
		var edge := _center + Vector2(direction * _screen.card_box().x * 0.5, 0)
		draw_line(edge - rail, edge + rail, LEAD, 9, true)
		draw_line(edge - rail, edge + rail, GOLD, 4, true)
		_jewel(edge)


func _jewel(at: Vector2) -> void:
	var cut := PackedVector2Array(
		[at + Vector2(0, -15), at + Vector2(9, 0), at + Vector2(0, 15), at - Vector2(9, 0)]
	)
	draw_polygon(cut, PackedColorArray([LIGHT, GOLD, Color("af632e"), GOLD]))
	cut.append(cut[0])
	draw_polyline(cut, LEAD, 3, true)
	draw_line(at - Vector2(0, 9), at + Vector2(0, 9), LIGHT, 2, true)
