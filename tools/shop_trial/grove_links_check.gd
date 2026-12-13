extends Node
## A small constructed shop. Exercise RecruitInput, the actual buy and hand
## swap, and compare the lit slots with the auras the game puts on the board.

const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Game := preload("res://tools/shop_trial/trial_controller.gd")
const Links := preload("res://tools/shop_trial/grove_links_rules.gd")

var _game: Game
var _screen: RecruitScreen
var _me: PlayerState


func _ready() -> void:
	_run.call_deferred()


func _start(mode: String) -> void:
	var flow := GameFlow.new()
	flow.content = Trial.content_for(mode)
	flow.session = flow.content.new_session(1)
	Trial.install(flow.session, mode)
	_game = Game.new()
	add_child(_game)
	_game.start(flow)
	_screen = _game.recruit
	_me = flow.human()


func _unit(id: StringName) -> Unit:
	var flow := _game.flow
	return flow.session.new_unit(flow.content.library.get_card(id), false)


func _refresh() -> void:
	_screen.forget_pointer()
	_game.flow.session.recruit.refresh_auras(_me)
	_game._show_recruit("")
	_screen.settle()


func _offer(index: int) -> void:
	_screen._pointer = _screen.shop_xy(index) + _screen.card_box() * 0.5
	_screen._tips.hover(_screen._pointer)
	assert(_screen._tips.hot == _screen.node_for("shop", index))


func _move(slot: int) -> void:
	_screen._pointer = _screen.slot_xy(slot) + _screen.card_box() * 0.5
	assert(_screen._input.move(_screen._pointer))


func _shows(slots: Array, title := "") -> bool:
	var links := _game._links
	if links.is_processing():
		links._process(0)
	if slots.is_empty():
		return not links.visible and links._cue.is_empty()
	assert(links.visible and links._cue.slots == slots, str(links._cue))
	assert(links._title.words == title)
	for label: GlassText in [links._title, links._detail]:
		assert(label.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		assert(label.get_rect().position.x > _screen.slot_xy(3).x + _screen.card_box().x)
		assert(label.get_rect().end.x < L1Layout.middle().end.x)
	return links.mouse_filter == Control.MOUSE_FILTER_IGNORE


func _toggle() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_H
	key.pressed = true
	_game._unhandled_key_input(key)


func _run() -> void:
	Sound.table = {}
	GameSettings.set_drop_by_middle(false, false)
	_start(Trial.SHIFT)
	_me.shop_units.assign(
		[&"the-old-hedge", &"wheat-raider", &"husk-sentry", &"harvest-piper", &"bitter-toad"]
	)
	_me.place(_unit(&"heath-adder"), 0)
	_me.place(_unit(&"bitter-toad"), 1)
	_me.place(_unit(&"blackthorn-sapling"), 2)
	_me.place(_unit(&"colour-sergeant"), 6)
	_me.gold = 16
	_refresh()
	assert(_offer_and_buy())
	assert(_swap())
	assert(_limits())
	_game.queue_free()
	_start(Trial.STAMPED)
	assert(_game._links == null and not _screen._stage.has_node("GroveLinks"))
	print("PASS: Grove offers, drop, hand swap, Root, Seed, Molt, H and older shop isolation.")
	get_tree().quit()


func _offer_and_buy() -> bool:
	var before := ViewAdapter.recruit_state(_game.flow)
	var uid := _game.flow.session._next_uid
	_offer(2)
	assert(_shows([6], "Molt beside the Sergeant"))
	_offer(3)
	assert(_shows([]))
	_offer(0)
	assert(_shows([0, 1], "Can gain Root 1"))
	assert(_game._links._detail.words == "No Compost yet.")
	_toggle()
	assert(_shows([]))
	_toggle()
	assert(_shows([0, 1], "Can gain Root 1"))
	_screen._tips._previewing = true
	assert(_shows([]))
	_screen._tips._previewing = false
	_screen._input.press(_screen._pointer)
	_move(3)
	assert(_shows([]))
	_move(5)
	assert(_shows([1], "Root 1"))
	_move(4)
	assert(_shows([0, 1], "Root 1"))
	assert(ViewAdapter.recruit_state(_game.flow) == before)
	assert(_game.flow.session._next_uid == uid)
	_screen._input.release(_screen._pointer)
	_screen.settle()
	assert(_shows([]))
	assert(_me.board[4].has_mechanic(Links.HEDGE))
	for slot: int in [0, 1]:
		assert(_me.board[slot].has_mechanic(Links.ROOT))
	return true


func _swap() -> bool:
	_offer(1)
	assert(_shows([4], "In front of the Hedge"))
	_screen._input.press(_screen._pointer)
	_move(0)
	# A direct drop on an occupied slot is a buy to hand. No Root there yet.
	assert(_shows([]))
	_screen._input.release(_screen._pointer)
	_screen.settle()
	var raider := _me.hand[0]
	assert(raider.def.id == &"wheat-raider")
	var hand := _screen.node_for("hand", 0)
	_screen._pointer = hand.position + Vector2(hand.size.x * 0.5, 50)
	_screen._input.press(_screen._pointer)
	_move(5)
	assert(_shows([0, 1, 2], "Seed feeds Root"))
	_move(4)
	# Replacing the Hedge removes its aura. The Sapling still has its own Root.
	assert(_shows([2], "Seed feeds Root"))
	_move(0)
	assert(_shows([4], "Root before Molt"))
	_toggle()
	assert(_shows([]) and _screen.is_holding())
	_toggle()
	assert(_shows([4], "Root before Molt"))
	_screen._input.release(_screen._pointer)
	_screen.settle()
	assert(_me.board[0] == raider and _me.hand[0].def.id == &"heath-adder")
	assert(raider.has_mechanic(Links.ROOT) and raider.has_mechanic(Links.SEED))
	return true


func _limits() -> bool:
	_me.place(_unit(&"hawthorn-warden"), 3)
	_me.place(_unit(&"harvest-piper"), 5)
	_me.shop_units[1] = &"wheat-raider"
	_me.shop_units[0] = &"the-old-hedge"
	_refresh()
	_offer(4)
	assert(_shows([4], "Root 1 from the Hedge"))
	_me.board[0].worked_this_turn = true
	_me.board[1].worked_this_turn = true
	_refresh()
	_offer(4)
	assert(_shows([]))
	_offer(1)
	assert(_shows([0, 1, 2, 3], "Seed feeds Root"))
	_me.hand.append(_unit(&"wheat-raider"))
	_refresh()
	_offer(1)
	assert(_shows([]))
	_me.gold = 0
	_refresh()
	_offer(0)
	assert(_shows([]))
	return true
