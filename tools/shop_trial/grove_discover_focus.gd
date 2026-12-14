extends Control
## Temporary comparisons on the real board. The picker still owns every input.

const Frame := preload("res://tools/shop_trial/grove_result_framing.gd")
const Compost := preload("res://src/content/thorn/lib/compost_rules.gd")
const HOLLY := &"thorn_holly_knight"
const THORNS := &"thorn_thorns"

var _screen: RecruitScreen
var _words: GlassBox
var _picture: Control
var _rest: Vector2


## Ask the actual aura about each legal placement, including Holly itself
## in front. Mark a current ally only for the gain it gets if it stays.
static func holly(
	game: GameSession, me: PlayerState, def: UnitDef, effect: BoundMechanic
) -> Dictionary:
	var gains: Dictionary[int, int] = {}
	var amount := 0
	var count := 0
	for place: int in game.geometry.slot_count:
		if game.recruit.play_slot_error(me, place, me.board[place] != null) != "":
			continue
		var view := ViewAdapter._aura_view(game, me, def, place, null)
		count = view.heap_size(Compost.HEAP)
		for slot: int in game.geometry.slot_count:
			var grants := effect.mechanic.aura_grants(view, place, slot, effect.params)
			var gain := 0
			for grant: Dictionary in grants:
				if grant.mechanic == THORNS:
					gain += CoreUtil.to_int(grant.amount)
			# A position-dependent bonus couldn't be quoted as one number.
			if gain > 0:
				if amount > 0 and amount != gain:
					return {}
				amount = gain
			if slot != place:
				if gains.has(slot) and gains[slot] != gain:
					return {}
				gains[slot] = gain
	var slots: Array[int] = []
	for slot: int in gains:
		if gains[slot] > 0:
			slots.append(slot)
	return {"compost": count, "gain": amount, "slots": slots} if not gains.is_empty() else {}


## ShiftClarity has already resolved the normal keyword entries. Keep its
## single panel and never turn a printed rate into a damage total.
static func describe(terms: Dictionary, card: Dictionary, display: Dictionary) -> void:
	var preview: Dictionary = card.get("holly", {})
	var gain: int = preview.get("gain", 0)
	if terms.has("thorns"):
		if gain > 0:
			terms.thorns.reminder = (
				"With Holly Knight in play, each front-row Briar "
				+ "deals %d extra damage to its attacker first." % gain
			)
		else:
			terms.thorns.reminder = display[THORNS].reminder_general
	if terms.has("compost") and not preview.is_empty():
		terms.compost.words = "%d in Compost" % preview.compost


func _init(screen: RecruitScreen, offset: Vector2) -> void:
	name = "DiscoverFocus"
	_screen = screen
	position = -offset
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 2
	process_priority = 1


func _process(_delta: float) -> void:
	var tips := _screen._tips
	var words := tips.tip.get_node_or_null("Words") as GlassBox
	if (
		not is_visible_in_tree()
		or not tips.tip.visible
		or tips._previewing
		or _screen._auras != null
		or _screen._compost != null
		or not CoreUtil.to_bool(_screen.get_parent().get("guidance"))
	):
		words = null
	if words == _words:
		return
	_clear()
	_words = words
	if words == null:
		return
	for offer: Dictionary in _screen.targets_of("discover"):
		if offer.node == tips.hot:
			var card: Dictionary = offer.card
			var preview: Dictionary = card.get("holly", {})
			for slot: int in preview.get("slots", []):
				_tag(slot, "+%d Thorns" % preview.gain, Frame.SAGE)
			return
	for starter: Dictionary in _screen.targets_of("board"):
		if starter.node == tips.hot:
			_pair(starter)
			return


func _clear() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	if is_instance_valid(_picture):
		_picture.show()
		if is_instance_valid(_words):
			_words.position = _rest
	_picture = null


## The enlarged portrait can hide the other copy. Keep its own reminder on
## the oak. Only the inspected unit gets a name, its twin gets a silver rim.
func _pair(starter: Dictionary) -> void:
	var card: Dictionary = starter.card
	if card.golden or not card.combines:
		return
	var other := -1
	for target: Dictionary in _screen.targets_of("board"):
		if target == starter or target.card.id != card.id or target.card.golden:
			continue
		if other >= 0:
			return
		other = target.index
	if other < 0:
		return
	var tip := _screen._tips.tip
	_picture = tip.get_node_or_null("Card") as Control
	if _picture == null:
		return
	_picture.hide()
	_rest = _words.position
	var slot: int = starter.index
	var edge := _screen.slot_xy(GlassScreen.FRONT_SLOTS - 1).x + _screen.card_box().x
	var x := (edge + L1Layout.middle().end.x - _words.size.x) * 0.5
	var y := minf(_screen.slot_xy(slot).y, _screen.geom("sill") - 16 - _words.size.y)
	_words.position = Vector2(x, y).round() - tip.position
	_tag(slot, str(card.name), Frame.HONEY)
	var twin := Line2D.new()
	twin.name = "Twin"
	twin.position = _screen.slot_xy(other)
	# Leave the crown open so the slot's Renown stays legible.
	twin.points = L1CardFace.unit_outline(_screen.card_box()).slice(1)
	twin.antialiased = true
	twin.width = 3.5
	twin.default_color = Color("bbdedc", 0.85)
	add_child(twin)


func _tag(slot: int, text: String, colour: Color) -> void:
	var center := _screen.slot_xy(slot) + _screen.card_box() * Vector2(0.5, 0.46)
	var band := GlassUi.pane(self, Rect2(0, 0, _screen.card_box().x, 40))
	band.name = "Focus_%d" % slot
	band.mouse_filter = MOUSE_FILTER_IGNORE
	band.layers = [Frame._shade("23453f", "0e2325")]
	var label := Label.new()
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", GlassPieces.display_font(800))
	label.add_theme_color_override("font_color", colour)
	label.add_theme_constant_override("line_spacing", -4)
	label.text = text
	label.size.x = band.size.x - 12
	label.position = Vector2(6, 4)
	band.add_child(label)
	for px: int in range(23, 15, -1):
		label.add_theme_font_size_override("font_size", px)
		label.size.y = label.get_minimum_size().y
		if label.size.y <= 60:
			break
	band.box_size.y = label.size.y + 8
	band.position = (center - band.box_size * 0.5).round()
	Frame._frame(band, 10, colour)
