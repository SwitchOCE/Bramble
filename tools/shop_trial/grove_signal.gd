extends Control
## Only when the first shop hands over to the second. The copper swords
## match the mark beside the next rival. Leave the oak free for drops.

const Glimpse := preload("res://tools/shop_trial/grove_glimpse.gd")
const Rival := preload("res://tools/shop_trial/grove_rival.gd")

var _glimpse: Glimpse
var _rival: Rival


static func offer(glimpse: Glimpse, rival: Rival) -> void:
	var session := glimpse._flow.session
	if session.round_number != 2 or glimpse._game.autoplay:
		return
	var seat := session.opponent_of(GameFlow.HUMAN)
	if Glimpse.last(session.fights, 2, seat, session.geometry).is_empty():
		return
	glimpse._screen._stage.add_child(new(glimpse, rival))


func _init(glimpse: Glimpse, rival: Rival) -> void:
	_glimpse = glimpse
	_rival = rival
	name = "ScoutRival"
	mouse_filter = MOUSE_FILTER_IGNORE
	var screen := glimpse._screen
	var left := L1Layout.middle().position.x
	size = Vector2(screen.slot_xy(0).x - left, 152)
	position = Vector2(left, screen.slot_xy(0).y + screen.card_box().y * 0.51).round()
	var center := size.x * 0.5
	var swords := L1ColumnArt.icon(RecruitColumns.SWORDS, Glimpse.COPPER, 40, 2.4)
	swords.position = Vector2(center - 20, 0).round()
	add_child(swords)
	var words: Array[String] = [
		"Scout your next rival", "Hover over the portrait", "by the crossed swords."
	]
	for i: int in words.size():
		var y: int = [38, 80, 111][i]
		var label := GlassUi.title(self, words[i], center, y, 30, Glimpse.GOLD)
		if i > 0:
			label.family = "body"
			label.weight = 500
			label.font_px = 26
			label.colour = Color("f5ebd3")
		label.stroke_width = 5
		label.stroke_colour = Color("1b120d")
		label.refresh()
		label.position.x = roundf(center - label.size.x * 0.5)
	hide()


func _draw() -> void:
	var center := Vector2(size.x * 0.5, 20)
	for side: float in [-1.0, 1.0]:
		var start := center + Vector2(side * 26, 0)
		draw_line(start, start + Vector2(side * 50, 0), Color("bb8257"), 2, true)


func _process(_delta: float) -> void:
	var flow := _glimpse._flow
	if (
		flow.session.round_number != 2
		or not flow.turns[1].is_empty()
		or _glimpse.visible
		or _rival._index >= 0
	):
		hide()
		queue_free()
		return
	var screen := _glimpse._screen
	visible = (
		_glimpse.guidance
		and not _glimpse._game.autoplay
		and _glimpse._game.phase == GameController.Phase.RECRUIT
		and not screen.is_discovering()
		and not screen.is_aiming()
		and screen._compost == null
		and screen._hover_allowed()
		and not screen._tips.tip.visible
		and not screen._tips._previewing
		and not screen._triple.active()
	)
