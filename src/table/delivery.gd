extends Control
## One receipt on the oak. A delayed recruit never counts towards the hand
## before arrival. Rebuild deliveries from this turn's events, including on retry.

const Cart := preload("res://src/table/leafmould.gd")
const Mail := preload("res://src/table/night_mail.gd")
const Practice := preload("res://src/table/practice_flow.gd")
const IVORY := Color("ffe5ab")
const LEAD := Color("110d1d")
const SKY := Color("cec8ff")

var _game: GameController
var _flow: Practice
var _screen: RecruitScreen
var _shown := -1
var _empty := true


func _init(game: GameController) -> void:
	name = "NightMail"
	_game = game
	_flow = game.flow as Practice
	_screen = game.recruit
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The left side is for scouting, even on the turn a parcel arrives.
	var left := _screen.slot_xy(GlassScreen.FRONT_SLOTS - 1).x + _screen.card_box().x
	size.x = L1Layout.middle().end.x - left - 44
	position.x = left + 22
	hide()


func _process(_delta: float) -> void:
	if not _screen.is_visible_in_tree():
		return
	if _shown != _screen.shown_count():
		_shown = _screen.shown_count()
		_fill()
	visible = (
		not _empty
		and not _game.autoplay
		and _game.phase == GameController.Phase.RECRUIT
		and not _screen.is_holding()
		and not _screen.is_aiming()
		and not _screen.is_discovering()
		and not _screen.show_leaderboard
		and not _screen._tips.tip.visible
		and not _screen._tips._previewing
		and _screen._hover_allowed()
		and _screen._compost == null
		and _screen._auras == null
		and not _screen._triple.active()
		and _flow.keepsake_offers().is_empty()
	)


func _fill() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var names := PackedStringArray()
	for parcel: Dictionary in Mail.pending(_flow.session, _flow.human()):
		names.append(str(parcel.name))
	var heading := "Night Mail  ·  Next turn"
	if names.is_empty():
		var arrivals := delivered(_flow)
		names = arrivals.cart
		var parcels: PackedStringArray = arrivals.mail
		if names.is_empty():
			heading = "Night Mail  ·  Delivered"
		else:
			heading = "Carter  ·  From Compost"
			if not parcels.is_empty():
				# Board hooks run before the standing Night Mail effect.
				heading = "Delivered"
				for i: int in names.size():
					names[i] = "Carter  ·  " + names[i]
				for i: int in parcels.size():
					parcels[i] = "Mail  ·  " + parcels[i]
		names.append_array(parcels)
	_empty = names.is_empty()
	if _empty:
		return
	_line(heading, 0, 26, SKY)
	for i: int in mini(names.size(), 4):
		var words := names[i]
		if i == 3 and names.size() > 4:
			words = "And %d more" % (names.size() - 3)
		_line(words, 45 + 34 * i, 24, IVORY)
	size.y = 45 + 34 * mini(names.size(), 4)
	position.y = roundf((_screen.geom("shopBot") + _screen.geom("sill") - size.y) * 0.5)
	queue_redraw()


## A Keepsake, Discover or Recruit target may cover the receipt before the
## player sees the shop. Leave it up until they actually change something.
static func delivered(flow: Practice) -> Dictionary[String, PackedStringArray]:
	var arrivals: Dictionary[String, PackedStringArray] = {
		"mail": PackedStringArray(), "cart": PackedStringArray()
	}
	if flow.turns.is_empty():
		return arrivals
	for action: Dictionary in flow.turns[-1]:
		if action.type not in ["keepsake", "pick", "recruit_target"]:
			return arrivals
	var game := flow.session
	var first := game.events.size()
	while first > 0:
		var event: Dictionary = game.events[first - 1]
		if event.round != game.round_number:
			break
		if event.type == "turn_start" and event.get("player") == GameFlow.HUMAN:
			break
		first -= 1
	# A gift can form a golden unit, including the Carter that sent it.
	# Read its source at payment time, before any such merge.
	var carts: Array[int] = []
	var waiting: Array[int] = []
	for unit: Unit in flow.human().waiting_pile:
		waiting.append(unit.uid)
	var parcel := false
	for i: int in range(first, game.events.size()):
		var event: Dictionary = game.events[i]
		if event.get("player") != GameFlow.HUMAN:
			continue
		if event.type == "trigger" and event.mechanic == Cart.TAKE:
			carts.append(CoreUtil.to_int(event.uid))
		elif event.type == "heap_remove" and event.heap == Mail.PILE:
			parcel = true
		elif event.type == "give_card" and (parcel or event.source_uid in carts):
			var label := game.library.get_card(StringName(str(event.id))).name
			if event.uid in waiting:
				label += " (waiting)"
			arrivals["mail" if parcel else "cart"].append(label)
			parcel = false
	return arrivals


func _line(words: String, y: int, px: int, tint: Color) -> void:
	var label := GlassUi.title(self, words, size.x / 2, y, px, tint)
	label.stroke_colour = LEAD
	label.stroke_width = 5
	label.refresh()
	label.scale = Vector2.ONE * minf(1.0, (size.x - 12) / maxf(1.0, label.size.x))
	label.position.x = roundf((size.x - label.size.x * label.scale.x) / 2)


func _draw() -> void:
	if _empty:
		return
	var mid := Vector2(size.x / 2, 37)
	draw_line(mid - Vector2(94, 0), mid + Vector2(94, 0), LEAD, 5)
	draw_line(mid - Vector2(94, 0), mid + Vector2(94, 0), Color("b295ba"), 2)
	var jewel := PackedVector2Array(
		[mid - Vector2(8, 0), mid - Vector2(0, 6), mid + Vector2(8, 0), mid + Vector2(0, 6)]
	)
	draw_colored_polygon(jewel, IVORY)
