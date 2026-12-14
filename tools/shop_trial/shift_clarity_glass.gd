extends GlassBox
## Use the post's silver, dark lead and teal. One piece of glass separates the
## terms with a hairline, leaving the card and its stat sources on their own.

const LEAD := Color("0b171d")
const SILVER := Color("c1d6d5")
const MINT := Color("b8ecdd")
const LIGHT := Color("ecfff9")
const PAD := 16.0

var _tabs := false
var _dim := false
var _lines: Array[float] = []


static func panel(terms: Array, width: float) -> GlassBox:
	var glass := new()
	glass.name = "ShiftDetails"
	glass.box_size.x = width
	var top := PAD
	for term: Dictionary in terms:
		if top > PAD:
			glass._lines.append(top + 9.0)
			top += 19.0
		top = glass._entry(term, top)
	glass.box_size.y = top + PAD
	glass.size = glass.box_size
	var limit := L1Layout.number("left.hover.h")
	if glass.size.y > limit:
		glass.scale = Vector2.ONE * limit / glass.size.y
	return glass


func _entry(term: Dictionary, top: float) -> float:
	var heading := str(term["words"])
	var icon := KeywordMark.make(term, true, 25)
	icon.position = Vector2(PAD, top + 1.0)
	add_child(icon)
	if icon.coin:
		heading = "Once a turn"
	var label := GlassUi.text_at(self, heading, Vector2(PAD + 33, top), 22, MINT)
	while label.size.x + label.position.x > box_size.x - PAD and label.font_px > 16:
		label.font_px -= 1
		label.refresh()
	var line := Label.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_override("font", GlassPieces.body_font(400, true))
	line.add_theme_font_size_override("font_size", 20)
	line.add_theme_color_override("font_color", Color("f6f0de"))
	line.add_theme_constant_override("line_spacing", 1)
	line.size.x = box_size.x - 2.0 * PAD
	line.position = Vector2(PAD, top + 31)
	line.text = str(term["reminder"])
	add_child(line)
	line.size.y = line.get_minimum_size().y
	return line.position.y + line.size.y


static func tab(card: Control, order: int, over: bool, loaned: bool) -> void:
	var words := "Reserve" if order == 0 else ("Waiting" if over else "Reserve %d" % order)
	card.add_child(_tab(card, words, over, loaned))


static func first(ghost: Control, who: String, loaned: bool) -> void:
	var glass := _tab(ghost, "%s · Reserve 1" % who, false, loaned)
	# Keep the name legible above the translucent fighter.
	glass.position.x += ghost.position.x
	glass.position.y = ghost.position.y - glass.size.y - 4
	ghost.get_parent().add_child(glass)


static func _tab(card: Control, words: String, over: bool, loaned: bool) -> GlassBox:
	var glass := new()
	glass.name = "ShiftTab"
	glass._tabs = true
	glass._dim = over
	var tag := GlassUi.title(glass, words, 0, 3, 22, Color("e2d7ba") if over else LIGHT)
	glass.size = Vector2(ceilf(tag.size.x) + 30, 54 if loaned else 33)
	tag.position.x = roundf((glass.size.x - tag.size.x) / 2.0)
	glass.position = Vector2((card.size.x - glass.size.x) / 2.0, -22).round()
	if loaned:
		GlassUi.title(glass, "1 fight", glass.size.x / 2.0, 29, 18, MINT)
	return glass


static func count(screen: RecruitScreen, available: int, limit: int) -> void:
	var hand := screen._front.get_node_or_null("HandCount") as Control
	if hand == null or screen._front.has_node("ShiftCount"):
		return
	for i: int in limit:
		var old := screen._front.get_node_or_null("ReserveLeft_%d" % i) as Control
		if old != null:
			old.hide()
	var label := GlassUi.title(
		screen._front,
		"Reserve %d/%d" % [available, limit],
		hand.position.x + hand.size.x / 2.0,
		hand.position.y - 34,
		22,
		MINT
	)
	label.name = "ShiftCount"
	label.stroke_colour = LEAD
	label.stroke_width = 4
	label.refresh()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var cut := 10.0
	var frame := PackedVector2Array(
		[
			Vector2(cut, 0),
			Vector2(w - cut, 0),
			Vector2(w, cut),
			Vector2(w, h - cut),
			Vector2(w - cut, h),
			Vector2(cut, h),
			Vector2(0, h - cut),
			Vector2(0, cut),
		]
	)
	var high := Color("276768") if _tabs else Color("233b41")
	var low := Color("123341") if _tabs else Color("171e27")
	if _dim:
		high = Color("4d4e4b")
		low = Color("25272a")
	draw_polygon(frame, PackedColorArray([high, high, high, low, low, low, low, high]))
	frame.append(frame[0])
	draw_polyline(frame, LEAD, 8.0, true)
	draw_polyline(frame, SILVER if _tabs and not _dim else Color("799296"), 4.0, true)
	draw_polyline(frame, LEAD, 2.0, true)
	for y: float in _lines:
		draw_line(Vector2(PAD, y), Vector2(w - PAD, y), Color("537578"), 1.5)
