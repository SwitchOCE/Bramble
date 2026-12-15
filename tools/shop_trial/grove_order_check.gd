extends "res://tools/shop_trial/grove_links_check.gd"
## The order only occupies the wood when a legal board move has no stronger cue.


func _run() -> void:
	Sound.table = {}
	GameSettings.set_drop_by_middle(false, false)
	_start(Trial.SHIFT)
	_me.place(_unit(&"hedge-knight"), 0)
	_me.place(_unit(&"bitter-toad"), 3)
	_refresh()
	var before := ViewAdapter.recruit_state(_game.flow)
	var uid := _game.flow.session._next_uid
	var links := _game._links
	_pick_up(3)
	await _step()
	assert(links._order == null)
	_move(0)
	await _step()
	var order := links._order
	assert(order != null and order.visible and not links.visible)
	assert(order.get_rect().position.x > _screen.slot_xy(3).x + _screen.card_box().x)
	assert(order.get_rect().end.x < RecruitTips.window_rect(true).end.x)
	assert(order.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	for child: Control in order.get_children():
		assert(child.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		assert(Rect2(Vector2.ZERO, order.size).encloses(child.get_rect()))
	for slot: int in GlassScreen.BOARD_SLOTS:
		_move(slot)
		await _step()
		var target := _screen.slot_xy(slot) - _screen.slot_xy(0)
		assert((order._slots[slot] - order._slots[0]).distance_to(target * order.SCALE) < 1.5)
		assert(order._numbers[slot].words == str(slot + 1))
		assert(order.visible == (slot != 3))
		if order.visible:
			assert(order._target == slot and order._source == 3)
			assert(order._caption.words == ("Earlier slot" if slot < 3 else "Later slot"))
	var elapsed := order._age
	_toggle()
	await _step()
	assert(not order.visible and _screen.is_holding())
	_toggle()
	await _step()
	assert(order.visible and order._target == 6 and order._age >= elapsed)
	_screen._pointer = _screen.shop_xy(1) + _screen.card_box() * 0.5
	assert(_screen._input.move(_screen._pointer))
	await _step()
	assert(not order.visible)
	_move(0)
	await _step()
	assert(order.visible and ViewAdapter.recruit_state(_game.flow) == before)
	assert(_game.flow.session._next_uid == uid)
	_screen._input.release(_screen._pointer)
	_screen.settle()
	await _step()
	assert(not order.visible and _me.board[0].def.id == &"bitter-toad")
	await _priority()
	await _redirect()
	print("PASS: attack slots, board swap, gift and loan priority, H, sale and cancellation")
	get_tree().quit()


func _priority() -> void:
	var order := _game._links._order
	_me.place(_unit(&"armsbearer"), 6)
	_refresh()
	_pick_up(6)
	_move(5)
	await _step()
	assert(order.visible and not _game._links.visible)
	_move(4)
	await _step()
	assert(not order.visible and _game._links._cue.slots == [0])
	_move(5)
	await _step()
	assert(order.visible and not _game._links.visible)
	await _cancel_drag()
	assert(not order.visible)
	_me.place(_unit(&"needle-pikeman"), 2)
	_refresh()
	_pick_up(2)
	_move(1)
	await _step()
	assert(not order.visible and _game._guide._gift == null)
	await _cancel_drag()
	_me.place(_unit(&"thimble-sentinel"), 1)
	_refresh()
	_pick_up(1)
	_move(0)
	await _step()
	assert(_game._guide._gift != null and not order.visible)
	await _cancel_drag()
	assert(_game._guide._gift == null and not order.visible)


func _pick_up(slot: int) -> void:
	_screen._pointer = _screen.slot_xy(slot) + _screen.card_box() * 0.5
	_screen._input.press(_screen._pointer)
	assert(_screen._input._press.kind == "board")


## Piper redirects the Scout's gift only while swapping with the Sister.
func _redirect() -> void:
	_game.queue_free()
	_start(Trial.SHIFT)
	_me.place(_unit(&"hedgerow-scout"), 0)
	_me.place(_unit(&"needle-sister"), 1)
	_me.place(_unit(&"harvest-piper"), 4)
	_refresh()
	_pick_up(4)
	_move(1)
	await _step()
	assert(_game._guide._gift != null and _game._links._order == null)
	_move(3)
	await _step()
	var order := _game._links._order
	assert(_game._guide._gift == null and order.visible and order._target == 3)
	var elapsed := order._age
	_move(1)
	await _step()
	assert(_game._guide._gift != null and not order.visible)
	_move(3)
	await _step()
	assert(order.visible and order._age >= elapsed)
	await _cancel_drag()


func _cancel_drag() -> void:
	_screen._input.focus_lost()
	_screen.settle()
	_screen.forget_pointer()
	await _step()


func _step() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
