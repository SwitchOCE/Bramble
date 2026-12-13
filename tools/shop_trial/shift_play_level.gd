extends Control
## One pane for the price change, including the turns when it would stay put.
## Keep the roundel's existing click area and the screen's own drag handling.

const MINT := Color("b4f3d9")
const LEAD := Color("0c1619")
const SLATE := Color("273844")
const SILVER := Color("9bb2b1")

var _screen: RecruitScreen
var _roundel := L1Layout.rect("shop.tier")
var _shown := -1
var _amount: GlassText
var _hint: GlassText
var _price: GlassText
var _pane: GlassBox
var _pending := 0


func _init(screen: RecruitScreen) -> void:
	name = "LevelSaving"
	_screen = screen
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(50, 36)
	position = _roundel.position + Vector2(_roundel.size.x - 13, -2)
	_amount = GlassUi.title(self, "?", 25, 3, 24)
	_amount.stroke_width = 2
	_amount.stroke_colour = LEAD
	_hint = GlassUi.title(self, "", 0, 0, 23, Color("f4e9ca"))
	_price = GlassUi.title(self, "", 0, 0, 25, MINT)
	for label: GlassText in [_hint, _price]:
		label.stroke_width = 4
		label.stroke_colour = LEAD
	# The screen follows its pointer before we extend its hover.
	process_priority = 1
	_refresh()


func _refresh() -> void:
	_shown = _screen.shown_count()
	var savings: Dictionary = _screen.state["shift_savings"]
	visible = not savings["max_tier"]
	if _pane != null:
		remove_child(_pane)
		_pane.queue_free()
		_pane = null
	if not visible:
		return
	_update_offer(savings)
	_pending = savings["pending"]
	_amount.words = "−%d" % _pending if _pending else "?"
	_amount.colour = MINT if _pending else Color("f4e9ca")
	_amount.refresh()
	_amount.position.x = roundf((size.x - _amount.size.x) / 2.0)
	queue_redraw()


## The line sits between shop prices and the front row. Put the purchase price
## in the empty arch so changing the last recruit visibly moves the offer.
func _update_offer(savings: Dictionary) -> void:
	_hint.hide()
	_price.hide()
	if not savings.has("offer_slot"):
		return
	var level: int = _screen.state["tier"]
	var slot: int = savings["offer_slot"]
	if slot < 0:
		_hint.words = (
			"Field a new purchase with a tribe. Level for a tier %d offer from another tribe."
			% (level + 1)
		)
		_hint.colour = Color("f4e9ca")
	else:
		_hint.words = (
			"Level this turn for a tier %d unit from another tribe in the marked slot."
			% (level + 1)
		)
		_hint.colour = MINT
		_price.words = "%d gold" % savings["offer_price"]
		_price.refresh()
		var center := _screen.shop_xy(slot) + _screen.card_box() * 0.5
		_price.position = (center - position - _price.size * 0.5).round()
		_price.show()
	_hint.refresh()
	var y := (_screen.geom("shopBot") + _screen.slot_xy(0).y) * 0.5
	_hint.position = (
		(Vector2(L1Layout.stage_size().x * 0.5, y) - position - _hint.size * 0.5).round()
	)
	_hint.show()


func _process(_delta: float) -> void:
	if not _screen.is_visible_in_tree():
		return
	if _shown != _screen.shown_count():
		_refresh()
	if not visible:
		return
	var savings: Dictionary = _screen.state["shift_savings"]
	if savings.has("offer_slot"):
		var clear := (
			not _screen.is_discovering()
			and _screen._compost == null
			and _screen._auras == null
			and _screen._stage.get_node_or_null("ScenarioGuide") == null
			and not _screen.is_aiming()
			and _screen._hover_allowed()
		)
		_hint.visible = clear
		_price.visible = clear and savings.has("offer_price")
	var here := _screen._pointer
	var hover := (
		(
			_roundel.grow_side(SIDE_RIGHT, 12).grow_side(SIDE_BOTTOM, 12).has_point(here)
			or get_rect().has_point(here)
		)
		and _screen._hover_allowed()
		and not _screen.is_discovering()
		and _screen._compost == null
	)
	if hover:
		var native := _screen._tips.tip.get_node_or_null("TierUpDrop") as Control
		if native != null:
			native.hide()
		if _pane == null:
			_explain()
	if _pane != null:
		_pane.visible = hover


func _explain() -> void:
	var savings: Dictionary = _screen.state["shift_savings"]
	var head := "Save on your next level"
	if savings["levelled"]:
		head = "You levelled this turn. Save again next turn."
	elif savings["saved"] == savings["cap"]:
		head = "You’ve saved the full %d gold." % savings["cap"]
	elif _pending:
		head = "End now to save %d more gold next turn." % _pending
	_pane = GlassBox.new()
	_pane.name = "SavingsTip"
	_pane.z_index = 20
	_pane.use_css("stage", "#tip .txt")
	add_child(_pane)
	var title := GlassUi.text_at(_pane, head, Vector2(20, 13), 26, MINT)
	var y := title.position.y + title.size.y + 6
	var width := title.size.x
	for words: String in [
		"End your turn with a unit you bought this turn",
		"on the board or ready in Reserve.",
		"Tier 1 saves 1 gold. Higher tiers save %d." % savings["step"],
		"Only the best counts each turn, up to %d in all." % savings["cap"],
		"Levelling resets your savings."
	]:
		var line := GlassUi.text_at(_pane, words, Vector2(20, y), 24)
		line.family = "body"
		line.weight = 400
		line.stroke_width = 0
		line.refresh()
		width = maxf(width, line.size.x)
		y += line.size.y + 3
	_pane.box_size = Vector2(width + 40, y + 15)
	_pane.refresh()
	_pane.position = Vector2(_roundel.position.x - width - 56, 20) - position


func _draw() -> void:
	var box := PackedVector2Array(
		[
			Vector2(9, 0),
			Vector2(41, 0),
			Vector2(50, 18),
			Vector2(41, 36),
			Vector2(9, 36),
			Vector2(0, 18)
		]
	)
	var top := Color("2a7569") if _pending else SLATE
	draw_polygon(box, PackedColorArray([top, top, top, LEAD, LEAD, top]))
	box.append(box[0])
	draw_polyline(box, LEAD, 7, true)
	draw_polyline(box, MINT if _pending else SILVER, 2, true)
