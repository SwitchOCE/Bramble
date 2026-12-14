extends Control
## A small piece of glass on the opening offer. Read the next card on the oak
## vacated by the scout. Neither the marker nor the preview is a shop target.

const LEAD := Color("0a1b20")
const EDGE := Color("7edaca")
const MINT := Color("ccffeb")
const CREAM := Color("fff0cc")
const GOLD := Color("ffda88")

var _screen: RecruitScreen
var _game: GameController
var _marker: GlassText
var _tier := 0
var _panel: Control
var _shown := -1
var _golden := false
var _face: GlassCard
var _words: GlassBox


func _init(screen: RecruitScreen) -> void:
	name = "TrailOffer"
	_screen = screen
	_game = screen.get_parent() as GameController
	mouse_filter = MOUSE_FILTER_IGNORE
	process_priority = 2
	z_index = RecruitInput.CARRIED_Z - 1
	_marker = GlassUi.title(self, "", 0, 0, 22, MINT)
	_marker.stroke_width = 2
	_marker.stroke_colour = LEAD
	hide()


func _process(_delta: float) -> void:
	if not _screen.is_visible_in_tree():
		hide()
		return
	if _shown != _screen.shown_count():
		_shown = _screen.shown_count()
		_clear()
	var savings: Dictionary = _screen.state.get("shift_savings", {})
	var offer: Dictionary = savings.get("trail", {})
	if (
		offer.is_empty()
		or not savings.get("trail_mode", false)
		or _screen.is_discovering()
		or _screen.is_aiming()
		or _screen._compost != null
		or _screen._triple.active()
		or not _screen._hover_allowed()
		or _screen.show_leaderboard
		or _game.autoplay
		or _game.phase != GameController.Phase.RECRUIT
	):
		hide()
		return
	var slot: int = offer.slot
	var source := _screen.node_for("shop", slot)
	var tips := _screen._tips
	var reading := tips.tip.visible and tips.hot == source and tips._icon_mark == null
	if not is_instance_valid(source) or (tips.tip.visible and not reading):
		hide()
		return
	var center := _screen.shop_xy(slot) + Vector2(_screen.card_box().x * 0.5, 20)
	if _tier != offer.tier:
		_tier = offer.tier
		_marker.words = "Tier %d next" % _tier
		_marker.refresh()
		_marker.position = (-_marker.size * 0.5).round()
	if position != center:
		position = center
		_clear()
	visible = reading or CoreUtil.to_bool(_game.get("guidance"))
	if reading and (_panel == null or _golden != tips._previewing):
		_clear()
		_golden = tips._previewing
		var lead: Dictionary = _screen.state.shop_units[slot]
		_present(lead, offer)
	if _panel != null:
		_panel.visible = reading


func _clear() -> void:
	if _panel != null:
		remove_child(_panel)
		_panel.queue_free()
		_panel = null
		_words = null
		_face = null


func _present(lead: Dictionary, offer: Dictionary) -> void:
	var flow := _game.flow
	var id := str(offer.id)
	var card := (
		ViewAdapter.printed_unit(flow.content, id, true)
		if _golden
		else ViewAdapter.card_from_id(flow.content, flow.session, id)
	)
	var center := (_screen.slot_xy(0).x + L1Layout.middle().position.x) * 0.5
	# Earlier practice guides sit on the left. The full-game guide sits on the right.
	var guide := _screen._stage.get_node_or_null("ScenarioGuide") as Control
	if guide != null and guide.position.x < _screen.slot_xy(0).x:
		center = L1Layout.middle().get_center().x * 2 - center
	var top := _screen.slot_xy(0).y + 31
	var bottom := _screen.geom("sill") - 20
	_panel = Control.new()
	_panel.name = "FollowingOffer"
	_panel.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_panel)
	_words = GlassParts.tip_text(card, false, PackedStringArray(), _screen._display_table())
	_words.border_colour = EDGE
	_words.refresh()
	var title := _words.get_child(0) as GlassText
	while title.size.x > _words.size.x - title.position.x * 2 and title.font_px > 18:
		title.font_px -= 1
		title.refresh()
	var height := bottom - top
	_words.scale = Vector2.ONE * minf(1.0, (height - 244) / _words.size.y)
	var box := _words.size * _words.scale
	var art := minf(233, height - box.y - 58)
	_panel.size = Vector2(360, art + box.y + 58)
	_panel.position = (Vector2(center, (top + bottom) * 0.5) - position - _panel.size * 0.5).round()
	var heading := "Golden preview" if _golden else "If you buy %s" % lead.name
	_line(heading, 0, 26, CREAM, 180, 360)
	_face = _screen._unit_card(card, art)
	_panel.add_child(_face)
	_face.position = Vector2(10, 43)
	var left := _face.position.x + _face.size.x + 6
	var width := _panel.size.x - left - 6
	var x := left + width / 2
	var y := _face.position.y + art / 2 - 55
	var both := CoreUtil.to_int(lead.price) + CoreUtil.to_int(offer.price)
	if _golden:
		_line("Regular copy", y + 17, 25, CREAM, x, width)
		_line("%d gold" % offer.price, y + 56, 29, GOLD, x, width)
	else:
		_line("In its slot", y, 25, CREAM, x, width)
		_line("%d more gold" % offer.price, y + 37, 29, MINT, x, width)
		_line("%d for both" % both, y + 77, 25, CREAM, x, width)
	_words.position = Vector2((_panel.size.x - box.x) * 0.5, art + 58).round()
	_panel.add_child(_words)


func _line(text: String, y: float, px: float, colour: Color, center: float, width: float) -> void:
	var label := GlassUi.title(_panel, text, 0, roundf(y), px, colour)
	label.stroke_width = 5
	label.stroke_colour = Color("140f0c")
	label.scale = Vector2.ONE * minf(1.0, width / label.size.x)
	label.position.x = roundf(center - label.size.x * label.scale.x * 0.5)


func _draw() -> void:
	var pane := PackedVector2Array(
		[
			Vector2(-81, 0),
			Vector2(-62, -17),
			Vector2(62, -17),
			Vector2(81, 0),
			Vector2(62, 17),
			Vector2(-62, 17)
		]
	)
	var deep := Color("123836")
	var sea := Color("23786b")
	draw_polygon(pane, PackedColorArray([EDGE, sea, sea, EDGE, deep, deep]))
	pane.append(pane[0])
	draw_polyline(pane, LEAD, 7, true)
	draw_polyline(pane, EDGE, 2, true)
	for side: float in [-1, 1]:
		var at := Vector2(side * 64, 0)
		draw_line(at - Vector2(4, 7), at + Vector2(3, 0), MINT, 3, true)
		draw_line(at + Vector2(3, 0), at - Vector2(4, -7), MINT, 3, true)
