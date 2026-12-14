extends "res://src/table/grove_shop_cast.gd"
## The ordinary market lets two units trade places on the ledge. Keep every
## spell, board drop and sale on its original path.

var _release_y := -1.0


func _init(game: GameController) -> void:
	super(game)


func cancel_drag() -> bool:
	if not _dragging or _press.kind != "hand" or not _press.node is GlassCard:
		return false
	focus_lost()
	return true


func cancel_aim() -> void:
	if not cancel_drag():
		super()


## The lower half of each resting unit is clipped off the stage. Never
## commit a swap when the pointer was released on that hidden half.
func release(at: Vector2) -> void:
	if at.y >= _screen._stage.size.y and cancel_drag():
		return
	_release_y = at.y
	super(at)
	_release_y = -1.0


## The dragged unit covers its target. Skip it and use the same card outline
## for preview and release. The Reserve tab also belongs to its unit.
func _swap_at(pressed: Dictionary, at: Vector2) -> int:
	if pressed.kind != "hand" or not pressed.node is GlassCard:
		return -1
	var sill := _screen.geom("sill")
	# Gripping the foot of a raised card can leave its centre above the hand
	# even at the screen edge. Keep its horizontal aim and allow for the lift.
	var pointer := _release_y if _release_y >= 0 else _screen._pointer.y
	if GameSettings.drop_by_middle() and pointer >= sill:
		if at.y < sill - CardCarry.RISE * _screen.card_box().y:
			return -1
		at.y = maxf(
			at.y, _screen.hand_place(0, CoreUtil.to_array(_screen.state.hand).size()).y + 48
		)
	elif at.y < sill:
		return -1
	var hand := _screen.targets_of("hand")
	hand.reverse()
	for hit: Dictionary in hand:
		var node: Control = hit.node
		if node == pressed.node or not node.is_visible_in_tree():
			continue
		if _screen._target_contains(hit, node, at):
			return CoreUtil.to_int(hit.index) if node is GlassCard else -1
	return -1


func _preview_drop(at: Vector2) -> void:
	var to := -1 if _screen._pointer.y >= _screen._stage.size.y else _swap_at(_press, at)
	var preview := _board._drop_preview as Preview
	if preview != null and preview.destination == to:
		return
	if preview != null or to >= 0:
		_board.clear_drop_preview()
	if to < 0:
		super(at)
		return
	# RecruitBoard also clears this on release, redraw or focus loss.
	_board._drop_preview = Preview.new(_screen, CoreUtil.to_int(_press.index), to)
	_screen._front.add_child(_board._drop_preview)


func _drop(pressed: Dictionary, at: Vector2) -> void:
	var to := _swap_at(pressed, at)
	if to < 0:
		super(pressed, at)
		return
	var target: Dictionary = _screen.state.hand[to]
	_screen.ask({"type": "swap_hand", "uid": pressed.card.uid, "target": target.uid})


class Preview:
	extends Control
	const Glass := preload("res://src/table/shift_clarity_glass.gd")
	const Posts := preload("res://src/table/guard_posts.gd")
	# The two-line Reserve plaque otherwise covers the lifted card's numbers.
	const LIFT := 28.0

	var destination: int
	var _hidden: Array[Control] = []
	var _rim: PackedVector2Array

	func _init(screen: RecruitScreen, from: int, to: int) -> void:
		name = "HandSwap"
		destination = to
		mouse_filter = MOUSE_FILTER_IGNORE
		# The rim belongs to the seat. It must pass behind the moving fighter's stats.
		z_index = RecruitInput.CARRIED_Z - 1
		var hand: Array = screen.state.hand
		var face := screen.card_box()
		var gap := screen.hand_place(from, hand.size())
		var displaced: Dictionary = hand[to]
		var ghost := screen._make_card("hand", displaced, {}) as GlassCard
		ghost.name = "HandReturn"
		Posts.dress_card(ghost, displaced, false)
		ghost.position = Vector2(gap.x, gap.y)
		ghost.modulate = Color(0.78, 0.88, 1.0, 0.65)
		add_child(ghost)
		var place := screen.hand_place(to, hand.size())
		var offset := Transform2D(0.0, Vector2(place.x, place.y))
		_rim = offset * L1CardFace.unit_outline(face)
		_rim.append(_rim[0])
		var incoming: Dictionary = hand[from]
		var lift := LIFT if incoming.get("shift_loan", false) else 0.0
		var label := GlassUi.title(
			self, "Swap", place.x + face.x * 0.5, place.y - 60 - lift, 26, RecruitBoard.SWAP_BLUE
		)
		label.stroke_colour = Glass.LEAD
		label.z_index = 2
		label.stroke_width = 5
		label.refresh()
		# A reservist can cross several others even when the other unit has no Reserve.
		var order := 0
		var limit: int = screen.state.get("reserve_limit", 0)
		for i: int in hand.size():
			var source := to if i == from else (from if i == to else i)
			var card: Dictionary = hand[source]
			if not card.has("shift_order"):
				continue
			order += 1
			if source == i and card.shift_order == order:
				continue
			var old := screen.node_for("hand", source).get_node_or_null("ShiftTab") as Control
			if old != null:
				old.hide()
				_hidden.append(old)
			var anchor := Control.new()
			anchor.mouse_filter = MOUSE_FILTER_IGNORE
			anchor.z_index = 2
			var seat := screen.hand_place(i, hand.size())
			anchor.position = Vector2(seat.x, seat.y)
			if i == to:
				anchor.position.y -= lift
			anchor.size = face
			anchor.name = "Position_%d" % i
			add_child(anchor)
			Glass.tab(anchor, order, order > limit, CoreUtil.to_bool(card.shift_loan))

	func _exit_tree() -> void:
		for tab: Control in _hidden:
			if is_instance_valid(tab):
				tab.show()

	func _draw() -> void:
		draw_polyline(_rim, Glass.LEAD, 9, true)
		draw_polyline(_rim, RecruitBoard.SWAP_BLUE, 4, true)
