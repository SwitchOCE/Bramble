extends Node
## Follow the slots in the view, including the two sides of the played fight.
## Each socket is a child of its actual slot, under Renown and target lighting.

const GuardGlass := preload("res://tools/shop_trial/guard_glass.gd")
const GuardPost := preload("res://src/content/pigeon/mechanics/guard_post.gd")

var _screen: GlassScreen
var _recruit: RecruitScreen
var _enabled := true
var _last_layout: Control
var _post: GuardGlass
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
	if _post != null:
		_post.occupied = _recruit.state["board"][_slot] != null and not _lifted()


func _lifted() -> bool:
	var held := _recruit._input._press
	return held.get("kind") == "board" and held.get("index") == _slot


func _refresh() -> void:
	_last_layout = _screen._tips.tip
	_post = null
	var slots: Array = _screen.state.get("slots", [])
	if _recruit != null:
		_row(slots, -1)
	else:
		for side: int in slots.size():
			_row(CoreUtil.to_array(slots[side]), side)


func _row(slots: Array, side: int) -> void:
	for i: int in slots.size():
		var slot: Dictionary = slots[i]
		for keyword: Dictionary in slot.get("keywords", []):
			if keyword["id"] == GuardPost.ID:
				_dress(i, side)
				return


func _dress(index: int, side: int) -> void:
	var key := "Slot_%d" % index if _recruit != null else "Slot_%d_%d" % [side, index]
	var slot := _screen._slots.get_node(key)
	var glass: GuardGlass = slot.get_node_or_null("GuardGlass")
	if glass == null:
		glass = GuardGlass.new()
		glass.tight = _recruit == null
		slot.add_child(glass)
		slot.move_child(glass, 0)
	glass.visible = _enabled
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
