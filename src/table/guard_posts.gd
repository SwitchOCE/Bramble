extends Node
## A Guard's shield travels with its card. A post belongs to its slot, under
## Renown and target lighting, and lends a shield only while occupied.

const FirstSpells := preload("res://src/table/first_spells.gd")
const GuardGlass := preload("res://src/table/guard_glass.gd")
const GuardPost := preload("res://src/content/pigeon/mechanics/guard_post.gd")
const Shoulders := preload("res://src/table/grove_guard_shoulders.gd")
const Medals := preload("res://src/table/keyword_medals.gd")

var _screen: GlassScreen
var _recruit: RecruitScreen
var _enabled := true
var _last_layout: Control
var _post: GuardGlass
var _borrowed: Shoulders
var _slot := -1


func _init(screen: GlassScreen) -> void:
	name = "GuardPosts"
	_screen = screen
	_recruit = screen as RecruitScreen


func set_enabled(on: bool) -> void:
	_enabled = on
	set_process(on)
	_refresh()


func _process(_delta: float) -> void:
	# The screen replaces its tip on every layout, including a cancelled carry
	# that rebuilt the slot pills without advancing the state.
	if _last_layout != _screen._tips.tip:
		_refresh()
	Medals.hover(_screen._tips)
	if _post != null:
		_post.occupied = _recruit.state["board"][_slot] != null and not _lifted()
		if _borrowed != null:
			_borrowed.visible = _post.occupied


func _lifted() -> bool:
	var held := _recruit._input._press
	return held.get("kind") == "board" and held.get("index") == _slot


func _refresh() -> void:
	_last_layout = _screen._tips.tip
	_post = null
	_borrowed = null
	var slots: Array = _screen.state.get("slots", [])
	if _recruit != null:
		_row(slots, -1)
	else:
		for side: int in slots.size():
			_row(CoreUtil.to_array(slots[side]), side)
	_fighters()
	Medals.hover(_screen._tips)


## A scouted fighter uses the same glass as its live counterpart. Show
## possession, never a prediction. Sortie can bypass the front row.
static func dress_card(
	card: GlassCard, data: Dictionary, rival: bool, enabled: bool = true
) -> Shoulders:
	Medals.dress(card, data, enabled)
	if "taunt" not in data.get("keywords", []):
		return null
	var shoulders: Shoulders = card.get_node_or_null("GuardShoulders")
	if shoulders == null:
		shoulders = Shoulders.new()
		card.add_child(shoulders)
		card.move_child(shoulders, card.get_node("Face").get_index())
	shoulders.rival = rival
	return shoulders


func _fighters() -> void:
	for target: Dictionary in _screen._targets:
		if target["kind"] not in ["board", "shop", "hand", "discover"]:
			continue
		if not target["node"] is GlassCard:
			continue
		var card: GlassCard = target["node"]
		var data: Dictionary = target["card"]
		var index: int = target["index"]
		# Face the other army. The back rank would hide a rival's top corners.
		var side := floori(index / float(GlassScreen.BOARD_SLOTS))
		var rival: bool = _recruit == null and side != _screen.state.get("you_side", 0)
		var shoulders := dress_card(card, data, rival, _enabled)
		if shoulders == null:
			continue
		shoulders.visible = _enabled
		# The recruit view includes the slot in keywords. Only the unit's
		# own Guard in mechanics can travel away from a Guard post.
		if (
			_post != null
			and target["kind"] == "board"
			and index == _slot
			and "taunt" not in data.get("mechanics", [])
		):
			_borrowed = shoulders
			_borrowed.visible = _enabled and not _lifted()


func _row(slots: Array, side: int) -> void:
	for i: int in slots.size():
		var slot: Dictionary = slots[i]
		var post := false
		var fallow := false
		for keyword: Dictionary in slot.get("keywords", []):
			post = post or keyword["id"] == GuardPost.ID
			fallow = fallow or keyword["id"] == FirstSpells.MARK
		if post:
			_dress(i, side, fallow)
			return


func _dress(index: int, side: int, fallow: bool) -> void:
	var key := "Slot_%d" % index if _recruit != null else "Slot_%d_%d" % [side, index]
	var slot := _screen._slots.get_node(key)
	var glass: GuardGlass = slot.get_node_or_null("GuardGlass")
	if glass == null:
		glass = GuardGlass.new()
		glass.tight = _recruit == null
		slot.add_child(glass)
		slot.move_child(glass, 0)
	glass.visible = _enabled
	glass.fallow = fallow
	for child: Node in slot.get_children():
		if child is GlassText:
			(child as GlassText).visible = not _enabled
	if _recruit != null:
		_post = glass
		_slot = index
		# One banner stays with the wood, over the hover rim but under a carry.
		var banner: CanvasItem = slot.get_node_or_null("Renown")
		if banner != null:
			banner.z_index = RecruitInput.CARRIED_Z - 1 if _enabled else 0
		var second: CanvasItem = _screen._back.get_node_or_null("Renown_%d" % index)
		if second != null:
			second.visible = not _enabled and not _lifted()
		var pill: CanvasItem = _screen._back.get_node_or_null("SlotKeyword_%d" % index)
		glass.occupied = pill != null and not _lifted()
		if pill != null:
			pill.visible = not _enabled and not _lifted()
	else:
		var card := _screen.node_for("board", side * GlassScreen.BOARD_SLOTS + index)
		glass.occupied = card != null
		if card != null:
			var pill: CanvasItem = card.get_node_or_null("SlotKeyword")
			if pill != null:
				pill.visible = not _enabled
