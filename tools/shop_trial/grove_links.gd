extends Control
## Two small cuts of lit glass on the lead, and one matching caption on the
## bare oak. The screen still owns every hover, card, press and drop.

const Links := preload("res://tools/shop_trial/grove_links_rules.gd")
const Guidance := preload("res://tools/shop_trial/recruit_guidance.gd")
const Order := preload("res://tools/shop_trial/grove_order.gd")
const Posts := preload("res://tools/shop_trial/guard_posts.gd")
const Meal := preload("res://tools/shop_trial/grove_meal.gd")
const RibbonView := preload("res://tools/shop_trial/grove_ribbon_view.gd")
const LEAD := Color("0b2019")
const GLASS := Color("68d8a0")
const LIGHT := Color("cdffce")
const AMBER := Color("ffb56d")
const PALE := Color("ffe5be")

var _screen: RecruitScreen
var _flow: GameFlow
var _guide: Guidance
var _focus: Control
var _drag := 0
var _drop := -1
var _shown := -1
var _cue: Dictionary
var _title: GlassText
var _detail: GlassText
var _gem: Vector2
var _caption: Vector2
var _shares: Array[GlassText] = []
var _fade: Tween
var _order: Order
var _front_order: FrontOrder
var _discs: Array[PreviewDisc] = []
var _carried: Array[PreviewDisc] = []
var _exchange: GlassCard


## Keep the slot numbers from Attack order. Light every front ally with
## Sortie after this drop. Leave empty or ineligible places dark.
class FrontOrder:
	extends Control
	const WIDTH := 280.0
	const BOX := Vector2(39, 70)

	var _numbers: Array[GlassText] = []
	var _slots: Array[Vector2] = []
	var _cut: PackedVector2Array
	var _rim: PackedVector2Array
	var _row: Array[int] = []

	func _init(gem: Vector2) -> void:
		name = "FrontOrder"
		mouse_filter = MOUSE_FILTER_IGNORE
		position = (gem - Vector2(WIDTH / 2, 151)).round()
		size = Vector2(WIDTH, 128)
		var heading := GlassUi.title(self, "Front row attack order", WIDTH / 2, 0, 25, Order.IVORY)
		heading.stroke_width = 5
		heading.stroke_colour = Order.LEAD
		_cut = Transform2D(0.0, -BOX * 0.5) * L1CardFace.unit_outline(BOX)
		_rim = _cut.duplicate()
		_rim.append(_cut[0])
		var count := GlassScreen.FRONT_SLOTS
		for i: int in count:
			var at := Vector2(WIDTH * 0.5 + 56 * (i - (count - 1) * 0.5), 81)
			_slots.append(at)
			var number := GlassUi.title(self, str(i + 1), at.x, 0, 29, LIGHT)
			number.lining = true
			number.stroke_width = 0
			number.shadow = {}
			number.refresh()
			number.position = (at - number.size * 0.5).round()
			_numbers.append(number)
		hide()

	func preview(row: Array[int]) -> void:
		_row = row
		for i: int in _numbers.size():
			var label := _numbers[i]
			var lit := _row[i] == Links.Front.FLYING
			label.visible = _row[i] != Links.Front.IDLE
			label.colour = LEAD if lit else Order.IVORY
			label.modulate.a = 1.0 if lit else 0.72
			label.queue_redraw()
		show()
		queue_redraw()

	func _draw() -> void:
		for i: int in _slots.size():
			draw_set_transform(_slots[i], 0)
			var lit := _row[i] == Links.Front.FLYING
			var fill := GLASS if lit else Order.GLASS
			if _row[i] == Links.Front.IDLE:
				fill = Order.LEAD
			draw_colored_polygon(_cut, fill)
			for n: int in 6:
				var a := _rim[n]
				var b := _rim[n + 1]
				var facet := PackedVector2Array([a, b, (a + b) * 0.31])
				var colour := fill.lightened(0.18) if n in [0, 4, 5] else fill.darkened(0.32)
				draw_colored_polygon(facet, colour)
			draw_polyline(_rim, Order.LEAD, 6, true)
			draw_polyline(_rim, LIGHT if lit else Color("897668"), 3.0 if lit else 1.5, true)


## Reuse the card's own glass, fitted type and golden rim. This overlay
## has no face or input. The real card keeps its numbers throughout.
class PreviewDisc:
	extends GlassCard

	var value: int
	var up: bool
	var radius: float
	var steady: bool

	func _init(slot: Vector2, source: GlassCard, change: Dictionary, carried := false) -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		var disc := stat_disc(str(change.stat))
		if carried:
			# Travel with the card, covering only the number that changes.
			position = Vector2(disc.x, disc.y) * source._k()
			card_height = source.card_height
		else:
			# Lift each loan to its own shoulder, above even a low grab.
			position = slot + Vector2(disc.x, L1Layout.number("card.h") - disc.y) * source._k()
			z_index = 2
			card_height = source.card_height * 1.17
		radius = disc.z
		golden = source.golden
		value = change.value
		up = change.up

	func _ready() -> void:
		texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		var rim := (
			(radius + L1Layout.number("card.stat.rim") + L1Layout.number("card.stat.outline"))
			* _k()
		)
		if not steady:
			var colour := GLASS if up else AMBER
			draw_circle(Vector2.ZERO, rim + 5, LEAD, true, -1, true)
			draw_circle(Vector2.ZERO, rim + 3, colour, true, -1, true)
		_draw_stat(value, Vector3(0, 0, radius), not up, 1.0, up)


func _init(game: GameController, guide: Guidance) -> void:
	name = "GroveLinks"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen = game.recruit
	_flow = game.flow
	_guide = guide
	# Read the final drop point after the card floats. The gift thread takes priority.
	process_priority = 1
	z_index = RecruitInput.CARRIED_Z - 1
	_screen.visibility_changed.connect(_clear)
	var board_edge := _screen.slot_xy(GlassScreen.FRONT_SLOTS - 1).x + _screen.card_box().x
	var center := (board_edge + L1Layout.middle().end.x) * 0.5
	_gem = Vector2(center, _screen.slot_xy(0).y + _screen.card_box().y * 0.65).round()
	_title = GlassUi.title(self, "", center, _gem.y + 14, 27, LIGHT)
	_detail = GlassUi.title(self, "", center, _gem.y + 49, 24, Color("f5ebd3"))
	_detail.family = "body"
	_detail.weight = 500
	hide()


func set_enabled(on: bool) -> void:
	set_process(on)
	_clear()


func _clear() -> void:
	_clear_discs()
	_focus = null
	_cue.clear()
	if _order != null:
		_order.hide()
	hide()


func _clear_discs() -> void:
	for label: GlassText in _shares:
		remove_child(label)
		label.queue_free()
	_shares.clear()
	if is_instance_valid(_exchange):
		_exchange.queue_free()
		_screen._front.remove_child(_exchange)
	if _front_order != null:
		_front_order.hide()
	for disc: PreviewDisc in _discs + _carried:
		if is_instance_valid(disc):
			disc.get_parent().remove_child(disc)
			disc.queue_free()
	_discs.clear()
	_carried.clear()


func _process(_delta: float) -> void:
	if not _screen.is_visible_in_tree():
		return
	if (
		_screen.is_discovering()
		or _screen.is_aiming()
		or _screen._compost != null
		or _screen._auras != null
		or _screen._tips._previewing
	):
		_clear()
		return
	var input := _screen._input
	var focus := _screen._tips.hot
	var drag := 0
	var drop := -1
	if input._dragging and input._carry != null:
		drag = input._carry.get_instance_id()
		focus = input._carry.node
		var at := input._drop_point(_screen._pointer)
		drop = _screen._board.slot_at(at)
		if drop < 0 and input._press.kind == "board":
			if at.y < _screen.geom("T0"):
				drop = Links.SELL
			elif at.y >= _screen.geom("sill"):
				drop = Links.TO_HAND
		if drop == -1 or _screen._pointer.x < 0:
			_clear()
			return
	elif not _screen._hover_allowed() or _screen._tips._icon_mark != null:
		_clear()
		return
	if not is_instance_valid(focus) or not focus is GlassCard:
		_clear()
		return
	if _focus == focus and _drop == drop and _drag == drag and _shown == _screen.shown_count():
		return
	_clear_discs()
	_focus = focus
	_drag = drag
	_drop = drop
	_shown = _screen.shown_count()
	_cue = {}
	if drop == Links.SELL or drop == Links.TO_HAND:
		var origin: int = input._press.index
		_cue = Links.leaving(_flow, _screen.state, origin, drop)
	else:
		for target: Dictionary in _screen._targets:
			if target.get("node") != focus:
				continue
			if target.kind == "hand" and drop < 0:
				_cue = _inspect_sale(target)
			if _cue.is_empty() and target.kind in ["board", "hand", "shop"]:
				var zone: String = target.kind
				var index: int = target.index
				_cue = Links.preview(_flow, _screen.state, zone, index, drop)
			break
	if _cue.has("carried"):
		var totals: Dictionary = _cue.carried
		_show_carried(focus as GlassCard, totals)
		_cue.erase("carried")
	if _cue.has("displaced"):
		var origin: int = input._press.index
		var displaced: Dictionary = _cue.displaced
		_show_exchange(origin, displaced)
		_cue.erase("displaced")
	# A ribbon lasts one proposal. Keep its thread and caption but suppress
	# its older copy, which doesn't check legality or account for loans.
	if _guide._gift != null:
		var copy := _guide._gift.get_node_or_null("SwapGhost") as GlassCard
		if copy != null:
			copy.hide()
		_cue.clear()
	visible = not _cue.is_empty()
	if visible:
		_show_cue()
	_preview_order(input, drop)


## One face in the seat the player opened. Keep the live card in the keeper
## and out of sight. The preview has no abilities, target or pointer input.
func _show_exchange(origin: int, face: Dictionary) -> void:
	var other := _screen.node_for("board", _drop) as GlassCard
	if not is_instance_valid(other) or not other.visible:
		return
	other.hide()
	_exchange = _screen._make_card("board", face, {}) as GlassCard
	_exchange.name = "BoardExchange"
	_exchange.position = _screen.slot_xy(origin)
	# The lifted back card can cover a front neighbour's lower corner.
	# Let that neighbour rise with it, keeping both discs on the glass.
	if _guide._gift == null and origin in _flow.session.geometry.in_front_of(_drop):
		_exchange.position.y -= _screen.card_box().y * CardCarry.RISE
		_exchange.set_raised(true)
	_exchange.modulate = Color(0.87, 0.94, 1.0)
	_screen._front.add_child(_exchange)
	Posts.dress_card(_exchange, face, false)
	var banner := _screen._slots.get_node_or_null("Slot_%d/Renown" % origin) as Control
	if banner != null and banner.z_index == 0:
		var renown: int = face.renown
		_exchange.add_child(GlassSlot.renown_banner(renown, _screen.card_box()))
	_exchange.tree_exiting.connect(_restore.bind(other, origin, face.uid), CONNECT_ONE_SHOT)


## Front is cleared on release or cancellation, before CardKeeper places the
## next board. Hand the position over only if this exact fighter arrived here.
func _restore(other: GlassCard, origin: int, uid: int) -> void:
	var at := _exchange.position
	_exchange = null
	_focus = null  # A cancelled carry can redraw without a new state.
	if not is_instance_valid(other):
		return
	other.show()
	var board: Array = _screen.state.get("board", [])
	if origin < board.size() and board[origin] is Dictionary and board[origin].uid == uid:
		other.position = at


## One conditional hint. The drag owns the warning, pins and exact drop.
func _inspect_sale(target: Dictionary) -> Dictionary:
	var me := _flow.human()
	var meal := Meal.preview(me, _screen.state, target)
	if meal.is_empty():
		return {}
	var title := "If you sell this"
	if not str(meal.get("gain", "")).is_empty():
		var eater := me.board[meal.slot]
		return Links._cue([eater.slot], title, "%s gains %s." % [eater.def.name, meal.gain])
	if not me.has_standing(RibbonView.Ribbon.ID):
		return {}
	var sold: Unit = meal.sold
	var twins := RibbonView.copies(_screen, sold.def.id, _focus)
	if twins.is_empty():
		return {}
	var slots: Array[int] = []
	for twin: Dictionary in twins:
		if twin.kind == "board":
			slots.append(twin.index)
	var count := "its twin" if twins.size() == 1 else "%d twins" % twins.size()
	return Links._cue(slots, title, "Black Ribbon marks %s." % count)


func _preview_order(input: RecruitInput, drop: int) -> void:
	if not visible and _guide._gift == null and drop >= 0 and input._press.get("kind") == "board":
		var from: int = input._press.index
		var move := {"type": "move", "from": from, "to": drop}
		var unit := _flow.human().board[from]
		if (
			from != drop
			and unit != null
			and unit.attack() > 0
			and RecruitActions.allows(_screen.state, move)
			and CombatUnit.from_unit(unit, -1, 0).query(Mechanic.Q_CANT_ATTACK, 0) == 0
		):
			# A sibling in the same space as the link caption. Never show both.
			if _order == null:
				_order = Order.new(_screen, _gem.x)
				_screen._stage.add_child(_order)
			_order.preview(from, drop, input._carry.get_instance_id())
			return
	if _order != null:
		_order.hide()


## Free of the caption layer, so an order preview still fits beside a move.
func _show_carried(source: GlassCard, totals: Dictionary) -> void:
	# Lifting strips the old slot's Renown. Colour a loss against the numbers
	# before pickup, even when the destination gives some of that Renown back.
	var original: Dictionary = _screen._input._press.card
	for stat: String in ["attack", "health"]:
		var lifted := source.attack if stat == "attack" else source.health
		var before: int = original[stat]
		var value: int = totals[stat]
		if value != lifted or value != before:
			var change := {"stat": stat, "value": value, "up": value >= before}
			var disc := PreviewDisc.new(Vector2.ZERO, source, change, true)
			disc.steady = value == before
			source.add_child(disc)
			source.move_child(disc, 0)  # Leave keyword marks above the rim.
			_carried.append(disc)


func _show_cue() -> void:
	_caption = _gem
	if _cue.has("shares"):
		_show_shares()
	if _cue.has("flight"):
		if _front_order == null:
			_front_order = FrontOrder.new(_gem)
			add_child(_front_order)
		var row: Array[int] = _cue.flight
		_front_order.preview(row)
	for change: Dictionary in _cue.get("discs", []):
		var slot: int = change.slot
		var source := _screen.node_for("board", slot) as GlassCard
		if not is_instance_valid(source) or source.is_held():
			continue
		var disc := PreviewDisc.new(_screen.slot_xy(slot), source, change)
		add_child(disc)
		_discs.append(disc)
	_title.words = _cue.title
	_title.colour = PALE if _cue.get("loss", false) else LIGHT
	_detail.words = _cue.detail
	for label: GlassText in [_title, _detail]:
		label.stroke_width = 5.0
		label.stroke_colour = Color("140f0c")
		label.refresh()
		label.position.x = roundf(_caption.x - label.size.x * 0.5)
	queue_redraw()
	if _fade != null:
		_fade.kill()
	modulate.a = 0.0
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", 1.0, 0.14)


## Keep each conditional gain attached to its source, clear of the actual stats.
## On a board hover the enlarged card takes one wing and the caption the other.
func _show_shares() -> void:
	if _drop < 0 and _guide._move != Guidance.NONE:
		_guide._place_detail()
		var centre := L1Layout.middle().get_center().x
		if _screen._tips.tip.position.x > centre:
			_caption.x = 2.0 * centre - _gem.x
	var shares: Array[String] = _cue.shares
	if shares.is_empty():
		return
	for i: int in shares.size():
		var slot: int = _cue.slots[i]
		var at := _screen.slot_xy(slot) + Vector2(_screen.card_box().x * 0.5, -34)
		var label := GlassUi.title(self, shares[i], at.x, at.y, 25, LIGHT)
		label.family = "body"
		label.weight = 700
		label.stroke_width = 5.0
		label.stroke_colour = LEAD
		label.refresh()
		var width := _screen.card_box().x + 4.0
		label.scale = Vector2.ONE * minf(1.0, width / label.size.x)
		label.position.x = roundf(at.x - label.size.x * label.scale.x * 0.5)
		label.z_index = 2
		_shares.append(label)
	var note := GlassUi.title(self, "No loans, auras or Renown.", _caption.x, _gem.y + 81, 21, PALE)
	note.family = "body"
	note.weight = 500
	note.refresh()
	note.position.x = roundf(_caption.x - note.size.x * 0.5)
	_shares.append(note)


func _draw() -> void:
	if _cue.is_empty():
		return
	var loss: bool = _cue.get("loss", false)
	var tint := AMBER if loss else GLASS
	var box := _screen.card_box()
	var lost: Array = _cue.get("lost", [])
	for slot: int in _cue.slots + lost:
		var center := _screen.slot_xy(slot) + box * 0.5
		for side: float in [-1.0, 1.0]:
			# Leave the shoulders clear for the price and the Guard post shield.
			var at := center + Vector2(side * box.x * 0.5, 12)
			# Keep both cuts visible around the lifted card covering a swap.
			if slot == _drop:
				at.x += side * 10
			if loss or slot in lost:
				_broken(at)
				continue
			var end := Vector2(0, 41)
			draw_line(at - end, at + end, Color(GLASS, 0.2), 15, true)
			draw_line(at - end, at + end, LEAD, 7, true)
			draw_line(at - end, at + end, GLASS, 4, true)
			_jewel(at)
	for side: float in [-1.0, 1.0]:
		draw_line(_caption, _caption + Vector2(side * 68, 0), Color(tint, 0.64), 2.0, true)
	if loss:
		_broken(_caption, true)
	else:
		_jewel(_caption)


## The same cut of glass, split in two. Readable even without the colour change.
func _broken(at: Vector2, caption := false) -> void:
	for sign_y: float in [-1.0, 1.0]:
		var tip := at + Vector2(0, sign_y * 18)
		var base := at + Vector2(0, sign_y * 4)
		if not caption:
			var end := at + Vector2(0, sign_y * 41)
			draw_line(tip, end, LEAD, 8, true)
			draw_line(tip, end, AMBER, 4, true)
		var offset := Vector2(10, -3)
		var shard := PackedVector2Array([tip, base + offset, base - offset])
		draw_polygon(shard, PackedColorArray([PALE, AMBER, AMBER]))
		shard.append(tip)
		draw_polyline(shard, LEAD, 3, true)


func _jewel(at: Vector2) -> void:
	var diamond := PackedVector2Array(
		[at + Vector2(0, -13), at + Vector2(8, 0), at + Vector2(0, 13), at - Vector2(8, 0)]
	)
	draw_polygon(diamond, PackedColorArray([LIGHT, GLASS, Color("277857"), LIGHT]))
	diamond.append(diamond[0])
	draw_polyline(diamond, LEAD, 3.0, true)
	draw_line(diamond[0] + Vector2(0, 4), diamond[2] - Vector2(0, 4), LIGHT, 2.0, true)
