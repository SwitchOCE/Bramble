extends Control
## Read the next card opposite the opening offer. Neither the marker nor the
## preview is a shop target.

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
	_marker = GlassUi.title(self, "", 0, 0, 18, MINT)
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
	var center := _screen.shop_xy(slot) + Vector2(_screen.card_box().x * 0.5, -13)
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
	var area := RecruitTips.window_rect(true).grow_side(SIDE_BOTTOM, -RecruitTips.CUE_HEIGHT)
	_panel = RecruitTips.frame(area.size, EDGE)
	_panel.name = "FollowingOffer"
	_panel.position = area.position - position
	add_child(_panel)
	var center := area.size.x * 0.5
	var heading := "Golden preview" if _golden else "If you buy %s" % lead.name
	_line(heading, 8, 26, CREAM, center, area.size.x - 32)
	_face = _screen._unit_card(card, RecruitTips.PORTRAIT_HEIGHT)
	_panel.add_child(_face)
	var foot := area.size.y - 45
	_line("Regular copy" if _golden else "In the same slot", 41, 21, MINT, center, area.size.x - 32)
	if _golden:
		_line("%d gold" % offer.price, foot, 27, GOLD, center, area.size.x - 32)
	else:
		var both := CoreUtil.to_int(lead.price) + CoreUtil.to_int(offer.price)
		_line("%d more gold" % offer.price, foot, 27, MINT, center * 0.5, center - 20)
		_line("%d for both" % both, foot, 27, GOLD, center * 1.5, center - 20)
	_words = GlassParts.tip_text(card, false, PackedStringArray(), _screen._display_table())
	_panel.add_child(_words)
	RecruitTips.arrange_card(_face, _words, Rect2(0, 69, area.size.x, foot - 69))


func _line(text: String, y: float, px: float, colour: Color, center: float, width: float) -> void:
	var label := GlassUi.title(_panel, text, 0, roundf(y), px, colour)
	label.stroke_width = 5
	label.stroke_colour = Color("140f0c")
	label.scale = Vector2.ONE * minf(1.0, width / label.size.x)
	label.position.x = roundf(center - label.size.x * label.scale.x * 0.5)


func _draw() -> void:
	var pane := PackedVector2Array(
		[
			Vector2(-58, 0),
			Vector2(-46, -14),
			Vector2(46, -14),
			Vector2(58, 0),
			Vector2(46, 14),
			Vector2(-46, 14)
		]
	)
	var deep := Color("123836")
	var sea := Color("23786b")
	draw_polygon(pane, PackedColorArray([EDGE, sea, sea, EDGE, deep, deep]))
	pane.append(pane[0])
	draw_polyline(pane, LEAD, 7, true)
	draw_polyline(pane, EDGE, 2, true)
