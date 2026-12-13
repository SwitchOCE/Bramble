extends Control
## A sale can also change auras and trigger death effects. Show only what
## gets eaten, on the eater itself, while the sale is still reversible.

const Locust := preload("res://src/content/locust/lib/locust.gd")
const LEAD := Color("06120f")
const SHADE := Color("0a211d")
const GLASS := Color("68d8a0")
const LIGHT := Color("cdffce")

var _screen: RecruitScreen
var _flow: GameFlow
var _held: Control
var _title: GlassText
var _gain: GlassText


func _init(game: GameController) -> void:
	name = "MealPreview"
	mouse_filter = MOUSE_FILTER_IGNORE
	_screen = game.recruit
	_flow = game.flow
	process_priority = 1
	z_index = RecruitInput.CARRIED_Z - 2
	size = _screen.card_box()
	_title = GlassUi.title(self, "Eats", size.x / 2, size.y / 2 - 38, 25, LIGHT)
	_gain = GlassUi.title(self, "", size.x / 2, size.y / 2 - 8, 32, Color.WHITE)
	_screen.visibility_changed.connect(_clear)
	hide()


func set_enabled(on: bool) -> void:
	set_process(on)
	_clear()


func _clear() -> void:
	_held = null
	hide()


func _process(_delta: float) -> void:
	var input := _screen._input
	if not input._dragging or input._carry == null or not _screen.is_visible_in_tree():
		if visible or _held != null:
			_clear()
		return
	var cue := _screen._front.get_node_or_null("SellCue") as Control
	if (
		cue == null
		or not cue.visible
		or not Rect2(0, 0, 1920, 1080).has_point(_screen._pointer)
		or input._drop_point(_screen._pointer).y >= _screen.geom("T0")
	):
		_clear()
		return
	if _held != input._carry.node:
		_held = input._carry.node
		_show_sale(input._press)


func _show_sale(pressed: Dictionary) -> void:
	hide()
	var me := _flow.human()
	var index := CoreUtil.to_int(pressed.index)
	var hand: bool = pressed.kind == "hand"
	var action := {"type": "sell", "hand": index} if hand else {"type": "sell", "slot": index}
	if pressed.kind not in ["board", "hand"] or not RecruitActions.allows(_screen.state, action):
		return
	var sold := me.hand[index] if hand else me.board[index]
	if sold == null or sold.is_spell() or sold.uid != CoreUtil.to_int(pressed.card.uid):
		return
	# Recruit removes the sale before dispatch. Copy only the array. Calling
	# remove_from_board here would also move the real unit out of its slot.
	var remaining := PlayerState.new()
	remaining.board = me.board.duplicate()
	if not hand:
		remaining.board[index] = null
	var eater := Locust.eater(remaining, sold)
	if eater != null:
		for effect: BoundMechanic in eater.hooks():
			if effect.id in [Locust.GORGE, Locust.GLUT]:
				var times := effect.params.num(&"times")
				var meal := [sold.stats.own_attack() * times, sold.stats.own_health() * times]
				_show_at(eater.slot, "+%d/+%d" % meal)
				return
	else:
		for unit: Unit in remaining.board_units():
			if unit.turn_counter(Locust.ATE) > 0:
				_show_at(unit.slot, "")
				return


func _show_at(slot: int, gain: String) -> void:
	position = _screen.slot_xy(slot)
	_gain.visible = not gain.is_empty()
	_title.words = "Eats" if _gain.visible else "Already ate"
	_title.colour = LIGHT if _gain.visible else Color("efdcbb")
	_title.position.y = size.y / 2 - (38 if _gain.visible else 17)
	_gain.words = gain
	for label: GlassText in [_title, _gain]:
		label.font_px = 25 if label == _title else 32
		label.refresh()
		while label.size.x > size.x - 12 and label.font_px > 14:
			label.font_px -= 1
			label.refresh()
		label.position.x = roundf((size.x - label.size.x) * 0.5)
	queue_redraw()
	show()


func _draw() -> void:
	var height := 79 if _gain.visible else 44
	var banner := Rect2(0, (size.y - height) / 2, size.x, height)
	draw_rect(banner, SHADE if _gain.visible else Color("282222"))
	draw_rect(banner, LEAD, false, 7)
	if _gain.visible:
		# Leave the Renown badge at the peak and keywords at the foot clear.
		var rim := L1CardFace.unit_outline(size)
		for edge: int in [1, 4]:
			draw_line(rim[edge], rim[edge + 1], LEAD, 11, true)
			draw_line(rim[edge], rim[edge + 1], GLASS, 5, true)
		draw_rect(banner, GLASS, false, 3)
