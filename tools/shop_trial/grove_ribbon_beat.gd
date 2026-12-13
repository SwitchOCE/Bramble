extends Node2D
## The opening counters travel with the fight. A replay can show the same
## marked starters, reserves and spent trades without consulting today's shop.

const Art := preload("res://tools/shop_trial/grove_keepsake_view_art.gd")
const Ribbon := preload("res://tools/shop_trial/grove_ribbon.gd")
const Reprisal := preload("res://tools/shop_trial/grove_reprisal.gd")
const WARM := Color("ffdd9c")
const CREAM := Color("fff6e2")
const HOLD := 162


class Mark:
	var ours: bool
	var units: Array[String] = []
	var death := -1
	var land := -1
	var source := ""
	var victim := ""


var marks: Array[Mark] = []
var _screen: FightScreen
var _clock := 0.0


func clear() -> void:
	marks.clear()
	hide()


func read(screen: FightScreen, plan: FightTimeline, strikes: Array[Reprisal.Strike]) -> void:
	_screen = screen
	var content := screen._tips.content
	if content == null or plan._events.is_empty():
		return
	var opening: Dictionary = plan._events[0]
	var counters: Array = opening.get("counters", [])
	for side: int in counters.size():
		var values: Dictionary = counters[side]
		var sale := CoreUtil.to_int(values.get(Ribbon.MARK, 0))
		var id := Ribbon.marked(content.library, sale)
		if id == &"":
			continue
		var mark := Mark.new()
		mark.ours = side == screen._you()
		for card: Dictionary in opening.boards[side]:
			if card.id == id:
				mark.units.append("u%d" % card.uid)
		for i: int in plan._events.size():
			var event: Dictionary = plan._events[i]
			if event.get("side", -1) != side:
				continue
			if event.type in ["summon", "reserve", "return"] and event.id == id:
				mark.units.append("u%d" % event.uid)
			if event.type == "death" and "u%d" % event.uid in mark.units:
				mark.death = plan._reveal[i]
				mark.source = _place(event) + "   " + content.library.get_card(id).name
				_find_kill(mark, "u%d" % event.uid, strikes, plan)
				break
		if not mark.units.is_empty():
			marks.append(mark)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Only the matching destroy can name a victim. A simultaneous trade just
## spends the Ribbon. Bitter Toad can strike on this same death.
func _find_kill(
	mark: Mark, source: String, strikes: Array[Reprisal.Strike], plan: FightTimeline
) -> void:
	for strike: Reprisal.Strike in strikes:
		if strike.ribbon and strike.source == source:
			var trigger: Dictionary = plan._events[strike.destroy - 1]
			var id := StringName(str(trigger.ribbon_victim))
			mark.land = strike.land
			var target: Dictionary = plan._events[strike.destroy]
			mark.victim = _place(target) + "   " + _screen._tips.content.library.get_card(id).name
			return


static func _place(event: Dictionary) -> String:
	var slot := CoreUtil.to_int(event.slot)
	return "F%d" % (slot + 1) if slot < 4 else "B%d" % (slot - 3)


func sync(clock: float) -> bool:
	_clock = clock
	visible = false
	for mark: Mark in marks:
		if mark.death < 0 or clock < maxi(mark.death, mark.land) + HOLD:
			visible = true
			queue_redraw()
			break
	return visible


func _draw() -> void:
	var badge := Art.texture(Ribbon.ID)
	for mark: Mark in marks:
		if mark.death < 0 or _clock < mark.death:
			for key: String in mark.units:
				var card := _screen._kept_node(key)
				if card != null:
					draw_set_transform_matrix(card.get_transform())
					draw_texture_rect(badge, Rect2(card.size.x - 44, 14, 46, 46), false)
					draw_set_transform(Vector2.ZERO)
			continue
		var age := _clock - maxi(mark.death, mark.land)
		if age >= 0 and age < HOLD:
			_caption(mark, badge, 1.0 - smoothstep(HOLD - 18, HOLD, age))


## Let the knot reach the killer before the caption appears. The two players
## have separate room on the oak, including when they trade marked units.
func _caption(mark: Mark, badge: Texture2D, alpha: float) -> void:
	draw_set_transform(Vector2(451, 705 if mark.ours else 367))
	var frame := PackedVector2Array(
		[
			Vector2(-169, -87),
			Vector2(169, -87),
			Vector2(184, -72),
			Vector2(184, 72),
			Vector2(169, 87),
			Vector2(-169, 87),
			Vector2(-184, 72),
			Vector2(-184, -72),
			Vector2(-169, -87)
		]
	)
	draw_colored_polygon(frame, Color("171421", 0.94 * alpha))
	draw_polyline(frame, Color("060912", alpha), 9, true)
	draw_polyline(frame, Color("997359", alpha), 3, true)
	draw_texture_rect(badge, Rect2(-30, -117, 60, 60), false, Color(Color.WHITE, alpha))
	var honey := Color(WARM, alpha)
	var plain := Color(CREAM, alpha)
	_line("Black Ribbon" if mark.ours else "Their Black Ribbon", -26, 26, honey)
	_line(mark.source, 11, 27, plain)
	if mark.land < 0:
		_line("Spent without a kill", 54, 24, honey)
	else:
		_line("took down", 39, 22, honey)
		_line(mark.victim, 70, 27, plain)
	draw_set_transform(Vector2.ZERO)


func _line(words: String, y: float, px: int, ink: Color) -> void:
	var font := GlassPieces.body_font(700)
	while font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 344 and px > 16:
		px -= 1
	draw_string(font, Vector2(-172, y), words, HORIZONTAL_ALIGNMENT_CENTER, 344, px, ink)
