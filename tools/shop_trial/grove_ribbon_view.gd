extends RefCounted
## Keep the last sale under the Keepsake. During a sale drag only, show the
## matches that would remain. Nothing here acts on the shop or reads a fight.

const Choice := preload("res://tools/shop_trial/grove_keepsake_view.gd")
const Ribbon := preload("res://tools/shop_trial/grove_ribbon.gd")
const Frame := preload("res://tools/shop_trial/grove_result_framing.gd")
const HONEY := Color("ffda94")
const CREAM := Color("ffe7d1")

var marked := &""
var matches := 0
var preview: Control
var _screen: RecruitScreen
var _flow: GameFlow
var _sale: GlassText
var _pins: Array[Control] = []
var _held: Control


func _init(keepsake: Control, screen: RecruitScreen, flow: GameFlow) -> void:
	_screen = screen
	_flow = flow
	_sale = GlassUi.title(keepsake, "", 34, 73, 22, HONEY)
	_sale.stroke_colour = Color("160f1c")
	_sale.stroke_width = 5


func refresh() -> String:
	_clear_preview()
	var library := _flow.content.library
	marked = Ribbon.marked(library, _flow.human().counter(Ribbon.MARK))
	_pin_copies(marked)
	matches = _pins.size()
	_sale.visible = marked != &""
	if not _sale.visible:
		return ""
	var label := library.get_card(marked).name
	_sale.words = label if matches > 0 else "No match"
	_sale.font_px = 22
	_sale.refresh()
	_fit(_sale, 34, 204)
	if matches == 0:
		return "Last sale was %s. No match." % label
	var on_board := 0
	for unit: Unit in _flow.human().board_units():
		if unit.def.id == marked:
			on_board += 1
	return "Last sale was %s. %d on the board, %d in hand." % [label, on_board, matches - on_board]


func _pin_copies(id: StringName) -> void:
	for pin: Control in _pins:
		if is_instance_valid(pin):
			pin.hide()
			pin.queue_free()
	_pins.clear()
	for target: Dictionary in copies(_screen, id, _held):
		var card: Control = target.node
		var pin := Choice.badge(Ribbon.ID)
		pin.size = Vector2(46, 46)
		pin.position = Vector2(card.size.x - 44, 14)
		card.add_child(pin)
		_pins.append(pin)


## A hand hover can point out a twin without moving the real Ribbon pins.
static func copies(screen: RecruitScreen, id: StringName, except: Control) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if id == &"":
		return found
	for zone: String in ["board", "hand"]:
		for target: Dictionary in screen.targets_of(zone):
			if target.node != except and target.card.id == id:
				found.append(target)
	return found


func sync(enabled: bool) -> void:
	var caption := _sale_caption() if enabled else null
	if caption == null:
		if _held != null or is_instance_valid(preview):
			_clear_preview()
			_pin_copies(marked)
	elif _held != _screen._input._carry.node or not is_instance_valid(preview):
		_clear_preview()
		_held = _screen._input._carry.node
		_preview(caption, StringName(str(_screen._input._press.card.id)))
	for pin: Control in _pins:
		if is_instance_valid(pin):
			pin.visible = enabled


## The coin and the warning change sides together. Use the actual drop rule
## even when the player has chosen to drop by the middle of the moving card.
func _sale_caption() -> Control:
	var input := _screen._input
	if not input._dragging or input._carry == null:
		return null
	var cue := _screen._front.get_node_or_null("SellCue") as Control
	var card: Dictionary = input._press.card
	if (
		cue == null
		or not cue.visible
		or not Rect2(0, 0, 1920, 1080).has_point(_screen._pointer)
		or input._drop_point(_screen._pointer).y >= _screen.geom("T0")
		or GlassScreen._is_spell(card)
	):
		return null
	return cue.get_node("SellCaption") as Control


func _preview(caption: Control, id: StringName) -> void:
	_pin_copies(id)
	var library := _flow.content.library
	var loss := marked != id and matches > 0
	var warning := "Unmark " + library.get_card(marked).name if loss else "Black Ribbon"
	var count := "No match for"
	if _pins.size() == 1:
		count = "1 match for"
	elif _pins.size() > 1:
		count = "%d matches for" % _pins.size()
	preview = Control.new()
	preview.name = "RibbonPreview"
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.size = Vector2(284, 119)
	preview.position = Vector2((caption.size.x - preview.size.x) * 0.5, 70)
	caption.add_child(preview)
	Frame.panel(preview, Rect2(Vector2.ZERO, preview.size))
	_fit(GlassUi.title(preview, warning, 142, 8, 27, Color("ffa480") if loss else HONEY), 142, 256)
	_fit(GlassUi.title(preview, count, 142, 44, 23, CREAM), 142, 256)
	_fit(GlassUi.title(preview, library.get_card(id).name, 142, 72, 28, CREAM), 142, 256)


static func _fit(label: GlassText, center: int, width: int) -> void:
	while label.size.x > width and label.font_px > 15:
		label.font_px -= 1
		label.refresh()
	label.position.x = roundf(center - label.size.x * 0.5)


func _clear_preview() -> void:
	if is_instance_valid(preview):
		preview.hide()
		preview.queue_free()
	preview = null
	_held = null
