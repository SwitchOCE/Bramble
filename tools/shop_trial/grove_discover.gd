extends Node
## Borrow the closed shop for a Discover. Your real formation and hand stay
## where they were, with their normal hover and the picker's input lock.

const Frame := preload("res://tools/shop_trial/grove_result_framing.gd")
const Focus := preload("res://tools/shop_trial/grove_discover_focus.gd")
const SPACE := 468.0
const CAPTION := 302.0
const CENTER_Y := 201.0
const GAP := 10.0

var _screen: RecruitScreen
var _panes: Dictionary[Control, GlassBox] = {}
var _reading: GlassBox
var _detail: GlassBox


static func install(screen: RecruitScreen, flow: GameFlow) -> void:
	# The tip is made after all hit areas, before the pointer is tested.
	# Tab and other redraws rebuild them without a new recruit state.
	screen._front.child_entered_tree.connect(_layout.bind(screen, flow))


static func _layout(child: Node, screen: RecruitScreen, flow: GameFlow) -> void:
	if child != screen._tips.tip or not screen.is_discovering():
		return
	var offers := screen.targets_of("discover")
	if offers.size() != 3:
		return
	if offers.any(func(t: Dictionary) -> bool: return not t.node is GlassCard):
		return
	_prepare(offers, screen.state, flow)
	var veil := screen._front.get_node("DiscoverVeil") as ColorRect
	veil.position = L1Layout.middle().position
	veil.size = Vector2(L1Layout.middle().size.x, screen.geom("shopBot"))
	veil.color = Color("10161c")
	Frame.panel(veil, Rect2(Vector2(6, 6), veil.size - Vector2(12, 12)))
	var row := new()
	row._screen = screen
	veil.add_child(row)
	row._place(offers)
	veil.add_child(Focus.new(screen, veil.position))


## A pick is Created. Only quote a sale or project an aura for a copy
## joining the hand as itself. Detached units don't spend a session ID.
static func _prepare(offers: Array[Dictionary], state: Dictionary, flow: GameFlow) -> void:
	var game := flow.session
	var player := flow.human()
	if game.recruit.gain_waits(player):
		return
	var inventory := {
		"board": state.board, "hand": state.hand, "shop_units": state.discover.options
	}
	var marks: Array = RecruitDuplicates.marks(inventory).shop
	for i: int in offers.size():
		var card: Dictionary = offers[i].card
		var data := card.duplicate()
		if marks[i] == RecruitDuplicates.Mark.TRIPLE:
			var types := GlassParts.unit_types(card)
			if types.is_empty():
				types = "unit"
			data.kind_line = "Tier %d · %s · Triple" % [card.tier, types]
		else:
			var def := game.library.get_card(StringName(str(card.id)))
			var unit := Unit.create(def, -1, false, game.registry, game.config.stat_max)
			data.sell_value = game.rules.sell_value(player, unit)
			for effect: BoundMechanic in unit.mechanics:
				if effect.id == Focus.HOLLY:
					data.holly = Focus.holly(game, player, def, effect)
		offers[i].card = data


func _place(offers: Array[Dictionary]) -> void:
	var title := _screen._front.get_node("DiscoverPrompt") as GlassText
	var waiting := _screen._front.get_node_or_null("DiscoverWaiting") as GlassText
	if waiting != null:
		title.words += "   ·   " + waiting.words
		waiting.hide()
	title.font_px = 34
	title.colour = Frame.HONEY
	title.refresh()
	var middle := L1Layout.middle()
	title.position = Vector2(middle.get_center().x - title.size.x / 2, 10).round()
	var face := _screen.card_box()
	var width := face.x + GAP + CAPTION
	for i: int in offers.size():
		var offer := offers[i]
		var card: Control = offer.node
		var left := middle.get_center().x + (i - 1) * SPACE - width / 2
		card.scale = Vector2.ONE / RecruitDiscover.SCALE
		card.position = Vector2(left, CENTER_Y - face.y / 2.0)
		var old := _screen._front.get_node("DiscoverText_%d" % i) as GlassBox
		old.hide()
		var data: Dictionary = offer.card
		var pane := GlassParts.tip_text(data, false, PackedStringArray(), _screen._display_table())
		get_parent().add_child(pane)
		pane.scale = _fit(pane)
		var center := Vector2(left + width - CAPTION * 0.5 - middle.position.x, CENTER_Y)
		pane.position = center - pane.size * pane.scale * 0.5
		# One press target for the face and text. RecruitInput still owns
		# cancellation on release over a different option, and the pick.
		var outline: PackedVector2Array = offer.poly
		for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
			var point := pane.position + pane.size * pane.scale * corner + middle.position
			outline.append((point - card.position) / card.scale)
		offer.poly = Geometry2D.convex_hull(outline)
		_panes[card] = pane
	# Hover cannot read a hidden shop card through a choice. The next
	# layout rebuilds the shop targets from the unchanged recruit state.
	for target: Dictionary in _screen._targets.duplicate():
		if target.kind in ["shop", "spell"]:
			_screen._targets.erase(target)


func _fit(pane: GlassBox) -> Vector2:
	var title := pane.get_child(0) as GlassText
	while title.size.x > pane.size.x - 2 * title.position.x and title.font_px > 18:
		title.font_px -= 1
		title.refresh()
	return Vector2.ONE * minf(CAPTION / pane.size.x, 266.0 / pane.size.y)


## Alt previews and reminders use the option's original detail, in place.
func _process(_delta: float) -> void:
	var tips := _screen._tips
	var pane: GlassBox = _panes.get(tips.hot)
	var words := tips.tip.get_node_or_null("Words") as GlassBox
	if not tips.tip.visible or pane == null or words == null:
		pane = null
		words = null
	if _reading == pane and _detail == words:
		return
	if _reading != null:
		_reading.show()
	_reading = pane
	_detail = words
	if pane == null:
		return
	pane.hide()
	words.border_colour = Frame.BRONZE
	words.refresh()
	words.scale = _fit(words)
	var center := pane.get_global_rect().get_center() - tips.tip.global_position
	words.position = center - words.size * words.scale * 0.5
