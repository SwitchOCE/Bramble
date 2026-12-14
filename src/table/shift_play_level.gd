extends Control
## One pane for the price change, including the turns when it would stay put.
## Keep the roundel's existing click area and the screen's own drag handling.

const Trail := preload("res://src/table/grove_trail_view.gd")
const MINT := Color("b4f3d9")
const LEAD := Color("0c1619")

var _screen: RecruitScreen
var _roundel := L1Layout.rect("shop.tier")
var _shown := -1
var _amount: GlassText
var _hint: GlassText
var _price: GlassText
var _pane: GlassBox
var _pending := 0
var _offer_ready := false
var _trail: Trail


func _init(screen: RecruitScreen) -> void:
	name = "LevelSaving"
	_screen = screen
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(50, 36)
	position = _roundel.position + Vector2(_roundel.size.x - 13, -2)
	_amount = GlassUi.title(self, "", 25, 3, 24, MINT)
	_amount.stroke_width = 2
	_amount.stroke_colour = LEAD
	_hint = GlassUi.title(self, "", 0, 0, 23, MINT)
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
	# An opening offer survives levelling to tier 6, when the savings vanish.
	if savings.get("trail_mode", false) and _trail == null:
		_trail = Trail.new(_screen)
		_screen._stage.add_child(_trail)
	visible = not savings["max_tier"]
	if _pane != null:
		remove_child(_pane)
		_pane.queue_free()
		_pane = null
	if not visible:
		return
	_update_offer(savings)
	_pending = savings["pending"]
	_amount.visible = _pending > 0
	_amount.words = "−%d" % _pending if _pending else ""
	_amount.refresh()
	_amount.position.x = roundf((size.x - _amount.size.x) / 2.0)
	queue_redraw()


## A second upgrade is legal if paid for. Use the actual actions rather than
## checking whether we've levelled. A possible sale belongs in the hover.
func _update_offer(savings: Dictionary) -> void:
	_hint.hide()
	_price.hide()
	var slot: int = savings.get("offer_slot", -1)
	var actions: Array = _screen.state["legal_actions"]
	_offer_ready = (
		not savings.get("trail_mode", false) and slot >= 0 and actions.has({"type": "upgrade"})
	)
	if not _offer_ready:
		return
	var level: int = _screen.state["tier"]
	_hint.words = (
		"Level for %d gold. The marked slot gets a tier %d unit from another tribe."
		% [_screen.state["upgrade_cost"], level + 1]
	)
	_price.words = "%d gold" % savings["offer_price"]
	_price.refresh()
	var center := _screen.shop_xy(slot) + _screen.card_box() * 0.5
	_price.position = (center - position - _price.size * 0.5).round()
	_hint.refresh()
	var y := (_screen.geom("shopBot") + _screen.slot_xy(0).y) * 0.5
	_hint.position = (
		(Vector2(L1Layout.stage_size().x * 0.5, y) - position - _hint.size * 0.5).round()
	)


func _process(_delta: float) -> void:
	if not _screen.is_visible_in_tree():
		return
	if _shown != _screen.shown_count():
		_refresh()
	if not visible:
		return
	if _offer_ready:
		var clear := (
			not _screen.is_discovering()
			and _screen._compost == null
			and _screen._auras == null
			and _screen._stage.get_node_or_null("ScenarioGuide") == null
			and not _screen.is_aiming()
			and _screen._hover_allowed()
		)
		_hint.visible = clear
		_price.visible = clear
	var here := _screen._pointer
	var hover := (
		(
			_roundel.grow_side(SIDE_RIGHT, 12).grow_side(SIDE_BOTTOM, 12).has_point(here)
			or (_amount.visible and get_rect().has_point(here))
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
		if hover:
			_hint.hide()
			_price.hide()


func _explain() -> void:
	var savings: Dictionary = _screen.state["shift_savings"]
	var tier := CoreUtil.to_int(_screen.state["tier"]) + 1
	var cost: int = _screen.state["upgrade_cost"]
	var shortfall := cost - CoreUtil.to_int(_screen.state["gold"])
	var price := "Tier %d · %d gold" % [tier, cost]
	if shortfall > 0:
		price += " · %d short" % shortfall
	var saved: int = savings["saved"]
	var cap: int = savings["cap"]
	var head := "Level savings · %d of %d gold" % [saved, cap]
	if savings["levelled"]:
		head = "You levelled this turn. Save again next turn."
	elif saved == cap:
		head = "You’ve saved the full %d gold." % cap
	elif _pending:
		head = (
			"Next turn · %d gold (%d of %d gold saved)" % [cost - _pending, saved + _pending, cap]
		)
	var lines: Array[String] = [price, head]
	if not savings["levelled"] and saved < cap:
		if _pending:
			var where := "in Reserve" if savings["in_reserve"] else "on the board"
			lines.append("%s %s saves %d gold." % [savings["recruit"], where, _pending])
		else:
			lines.append("Field a new purchase. In hand, it needs Reserve.")
			lines.append("Look for that keyword or cast Second Shift.")
		lines.append(
			"Only the best counts each turn. Tier 1 saves 1 gold, others %d." % savings["step"]
		)
	var offer := "Extra offer · Level this turn before refreshing"
	if savings.get("trail_mode", false):
		if savings.has("trail"):
			lines.append("Levelling keeps the marked offer.")
			lines.append("It ends on refresh or next turn, even if you freeze.")
	elif savings.has("offer_price"):
		var slot := CoreUtil.to_int(savings["offer_slot"]) + 1
		var extra: int = savings["offer_price"]
		lines.append(offer)
		lines.append("Keep the recruit from shop slot %d on the board." % slot)
		lines.append("That slot gets a tier %d unit from another tribe." % tier)
		lines.append("Buy it for %d more gold (%d in all)." % [extra, cost + extra])
	elif savings.has("offer_slot"):
		offer = "No extra offer if you level now"
		lines.append(offer)
		lines.append("Field a new recruit with a tribe. Level before refreshing.")
		lines.append("Its shop slot gets a tier %d unit from another tribe." % tier)
	_pane = GlassBox.new()
	_pane.name = "SavingsTip"
	_pane.z_index = 20
	_pane.use_css("stage", "#tip .txt")
	add_child(_pane)
	var y := 13.0
	var width := 0.0
	for words: String in lines:
		if words == offer:
			y += 9
		var title := words == price or words == head or words == offer
		var line := GlassUi.text_at(_pane, words, Vector2(20, y), 26 if title else 24)
		if title:
			line.colour = MINT
		else:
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
	if not _pending:
		return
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
	var top := Color("2a7569")
	draw_polygon(box, PackedColorArray([top, top, top, LEAD, LEAD, top]))
	box.append(box[0])
	draw_polyline(box, LEAD, 7, true)
	draw_polyline(box, MINT, 2, true)
