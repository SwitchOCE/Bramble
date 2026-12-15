extends Node
## A small constructed shop. Exercise RecruitInput, the actual buy and hand
## swap, and compare the lit slots with the auras the game puts on the board.

const Trial := preload("res://src/table/trial_recruit.gd")
const Game := preload("res://src/table/trial_controller.gd")
const Links := preload("res://src/table/grove_links_rules.gd")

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


func _unit(id: StringName, golden := false) -> Unit:
	var flow := _game.flow
	return flow.session.new_unit(flow.content.library.get_card(id), golden)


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
		return not links.visible and links._cue.is_empty() and links._discs.is_empty()
	assert(links.visible and links._cue.slots == slots, str(links._cue))
	assert(links._title.words == title)
	for label: GlassText in [links._title, links._detail]:
		assert(label.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		assert(label.get_rect().position.x > _screen.slot_xy(3).x + _screen.card_box().x)
		assert(label.get_rect().end.x < RecruitTips.window_rect(true).end.x)
	return links.mouse_filter == Control.MOUSE_FILTER_IGNORE


func _totals() -> Dictionary:
	var links := _game._links
	var found := {}
	var changes: Array = links._cue.get("discs", [])
	assert(links._discs.size() == changes.size())
	for i: int in changes.size():
		var change: Dictionary = changes[i]
		var disc := links._discs[i]
		var slot: int = change.slot
		var at := disc.position - _screen.slot_xy(slot)
		var half := _screen.card_box() * 0.5
		assert(at.y < half.y and (at.x < half.x) == (change.stat == "attack"))
		assert(links.z_index + disc.z_index > RecruitInput.CARRIED_Z)
		assert(disc.is_visible_in_tree() and disc.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		assert(disc.up == change.up and disc.value == change.value)
		found["%d:%s" % [change.slot, change.stat]] = disc.value
	return found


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
	_start(Trial.SHIFT)
	assert(_loans())
	_game.queue_free()
	_start(Trial.SHIFT)
	assert(_growth())
	_game.queue_free()
	_start(Trial.SHIFT)
	assert(_stacked())
	_game.queue_free()
	_start(Trial.SHIFT)
	assert(_hedge_swap())
	_game.queue_free()
	_start(Trial.SHIFT)
	assert(_overlap())
	_game.queue_free()
	_start(Trial.SHIFT)
	assert(_renown())
	_game.queue_free()
	_start(Trial.SHIFT)
	assert(_sortie())
	_game.queue_free()
	_start(Trial.SHIFT)
	assert(_leaders())
	_game.queue_free()
	_start(Trial.SHIFT)
	assert(_overrun())
	_game.queue_free()
	_start(Trial.SHIFT)
	assert(_gift_exchange())
	_game.queue_free()
	_start(Trial.SHIFT)
	assert(_sword_heir())
	_game.queue_free()
	_start(Trial.SHIFT)
	assert(_post_exchange())
	_game.queue_free()
	_start(Trial.STAMPED)
	assert(_game._links == null and not _screen._stage.has_node("GroveLinks"))
	print(
		"PASS: Grove offers, swaps, gifts, loans, Grow, Root, Renown, Sortie, Overrun, Seed, Molt and H."
	)
	get_tree().quit()


## A Knight with printed, granted and borrowed Fury. Neither the Shield-bearer's
## loan nor Renown goes to Sword-heir, even though both are on the Knight's face.
func _sword_heir() -> bool:
	var knight := _unit(&"hedge-knight")
	knight.stats.perm_attack = 3
	knight.stats.perm_health = 3
	knight.stats.turn_attack = 4
	assert(knight.grant_effect(_game.flow.session.registry, &"badger_fury", {"fury": 2}))
	_me.place(knight, 1)
	_me.slots[1].renown = 5
	_me.place(_unit(&"dame-of-the-old-sett"), 2)
	_me.place(_unit(&"harvest-piper"), 4)
	_me.place(_unit(&"sett-shield-bearer"), 5)
	_me.place(_unit(&"needle-sister"), 6)
	_me.shop_units[0] = &"sword-heir"
	_me.gold = 0
	_refresh()
	_offer(0)
	assert(_shows([]))
	_me.gold = 12
	var heir := _unit(&"sword-heir", true)
	_me.hand.append(heir)
	_refresh()
	assert(knight.attack() == 14 and knight.health() == 24)
	var before := RecordState.state_hash(_game.flow.session)
	var links := _game._links
	_offer(0)
	assert(_shows([1, 2], "Sword-heir can inherit") and links._shares.is_empty())
	assert(Links.preview(_game.flow, _screen.state, "shop", 0, 4).is_empty())
	_screen.forget_pointer()
	_drag_hand(0)
	_move(4)
	assert(_shows([1], "Sword-heir’s gain"))
	assert(links._cue.shares == ["+10/+22 · Fury 3"])
	_move(5)
	assert(_shows([1, 2], "Sword-heir’s gain"))
	assert(links._cue.shares == ["+10/+22 · Fury 3", "+12/+32"])
	for i: int in 2:
		var label := links._shares[i]
		var pos := _screen.slot_xy(i + 1)
		assert(label.words == links._cue.shares[i])
		assert(label.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		var box := Rect2(label.position, label.size * label.scale)
		assert(box.end.y < pos.y)
		assert(absf(box.get_center().x - pos.x - _screen.card_box().x / 2) < 1)
	_move(0)
	links._process(0)
	assert(links._title.words == "No ally in front" and links._shares.is_empty())
	assert(RecordState.state_hash(_game.flow.session) == before)
	_move(4)
	_screen._input.release(_screen._pointer)
	_screen.settle()
	assert(_me.board[4] == heir)
	_screen._pointer = _screen.slot_xy(4) + _screen.card_box() * 0.5
	_screen._tips.hover(_screen._pointer)
	_game._guide._sync()
	var rest := _screen._tips.tip.position
	assert(_shows([1], "Sword-heir’s gain") and _screen._tips.tip.position == rest)
	_toggle()
	assert(_shows([]) and links._shares.is_empty() and _screen._tips.tip.position == rest)
	_toggle()
	assert(_shows([1], "Sword-heir’s gain"))
	# Lift the other half of a swap. Only the Dame is in front of the new seat.
	_drag_board(6)
	_move(4)
	_game._guide._sync()
	assert(_shows([2], "Sword-heir’s gain") and links._cue.shares == ["+12/+32"])
	assert(_displaced() == Vector2i(6, 18))
	_screen._input.focus_lost()
	_screen.settle()
	_me.place(_unit(&"hedgerow-scout"), 0)
	_refresh()
	_drag_board(0)
	_move(4)
	_game._guide._sync()
	assert(_game._guide._gift != null and _shows([]) and links._shares.is_empty())
	_screen._input.focus_lost()
	_screen.settle()
	return _me.board[4] == heir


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
	assert(_shows([]) and _game._links._exchange == null)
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
	assert(_shows([4], "Root before Molt") and _game._links._exchange == null)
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


## Seed 105, field 1840, turn 13. Recreate the relevant slots and check the
## cue against the real hand swap without simulating twelve shops in the test.
func _loans() -> bool:
	_me.shop_units[2] = &"sett-shield-bearer"
	_me.gold = 3
	_me.place(_unit(&"lone-hawthorn"), 0)
	_me.place(_unit(&"swarm-lord"), 1)
	_me.place(_unit(&"old-brock"), 2)
	_me.place(_unit(&"widow-thimble"), 5)
	_me.place(_unit(&"mother-midden"), 4)
	_me.board[4].worked_this_turn = true
	var spare := _unit(&"the-oakfeller")
	_me.place(spare, 6)
	_refresh()
	_offer(2)
	assert(_shows([1, 2], "Can lend Health"))
	assert(_totals().is_empty())
	assert(_game._links._detail.words == "Buy, then swap from hand.")
	_me.remove_from_board(spare)
	_refresh()
	_offer(2)
	assert(_shows([1, 2], "Can lend Health"))
	assert(_game._links._detail.words == "Place behind an ally.")
	_screen._input.press(_screen._pointer)
	_move(6)
	assert(_shows([2], "Lends 8 Health"))
	assert(_totals() == {"2:health": 28})
	_move(5)
	assert(_shows([]))
	_screen._input.release(_screen._pointer)
	_screen.settle()
	assert(_me.hand[0].def.id == &"sett-shield-bearer")
	# A pointer may still be over an offer that was just bought.
	assert(Links.preview(_game.flow, _screen.state, "shop", 2, 6).is_empty())
	assert(Links.preview(_game.flow, _screen.state, "board", 6, 5).is_empty())
	var before := ViewAdapter.recruit_state(_game.flow)
	var uid := _game.flow.session._next_uid
	var hand := _screen.node_for("hand", 0)
	_screen._pointer = hand.position + Vector2(hand.size.x * 0.5, 50)
	_screen._input.press(_screen._pointer)
	_move(5)
	assert(_shows([1, 2], "Lends 8 Health"))
	assert(_totals() == {"1:health": 18, "2:health": 28})
	_toggle()
	assert(_shows([]) and _screen.is_holding())
	_toggle()
	assert(_shows([1, 2], "Lends 8 Health"))
	assert(_totals() == {"1:health": 18, "2:health": 28})
	_move(4)
	assert(_shows([]))
	_move(3)
	assert(_shows([]))
	_move(5)
	assert(_shows([1, 2], "Lends 8 Health"))
	assert(ViewAdapter.recruit_state(_game.flow) == before and _game.flow.session._next_uid == uid)
	_screen._input.release(_screen._pointer)
	_screen.settle()
	assert(_shows([]) and _me.hand[0].def.id == &"widow-thimble")
	assert(_me.board[1].health() == 18 and _me.board[2].health() == 28)
	return _change_loan()


func _change_loan() -> bool:
	var arms := _unit(&"armsbearer", true)
	arms.stats.perm_attack = 2
	_me.place(arms, 6)
	_me.slots[6].renown = 1
	_me.slots[5].renown = 4
	_refresh()
	assert(arms.attack() == 9 and _me.board[5].health() == 12)
	var before := ViewAdapter.recruit_state(_game.flow)
	_screen._pointer = _screen.slot_xy(6) + _screen.card_box() * 0.5
	_screen._input.press(_screen._pointer)
	_move(5)
	assert(_shows([1, 2], "Lends 12 Attack"))
	var carried := _carried(true)
	var displaced := _displaced()
	var totals := _totals()
	assert(totals.size() == 4 and totals["1:health"] == 10 and totals["2:health"] == 29)
	for change: Dictionary in _game._links._cue.discs:
		assert(change.up == (change.stat == "attack"))
	_screen._input.focus_lost()
	_screen.settle()
	assert(_shows([]) and ViewAdapter.recruit_state(_game.flow) == before)
	_game.request({"type": "move", "from": 6, "to": 5})
	assert(arms.attack() == 12 and _me.board[6].health() == 9)
	assert(carried == Vector2i(arms.attack(), arms.health()))
	assert(displaced == Vector2i(_me.board[6].attack(), _me.board[6].health()))
	assert(_me.board[1].stats.aura_attack == 12 and _me.board[2].stats.aura_attack == 12)
	assert(_me.board[1].health() == 10 and _me.board[2].health() == 29)
	for slot: int in [1, 2]:
		assert(_me.board[slot].attack() == totals["%d:attack" % slot])
		assert(_me.board[slot].health() == totals["%d:health" % slot])
	# Moving the borrower out of reach changes only its Attack.
	_screen.settle()
	_drag_board(1)
	_move(0)
	assert(_shows([]) and _game._links._carried.size() == 1)
	var borrower := _carried(false)
	displaced = _displaced()
	assert(displaced.x == _me.board[0].attack() + arms.attack())
	_screen._input.release(_screen._pointer)
	_screen.settle()
	assert(borrower == Vector2i(_me.board[0].attack(), _me.board[0].health()))
	assert(displaced == Vector2i(_me.board[1].attack(), _me.board[1].health()))
	return true


## The Guard post stays even when the Guard goes. The King's Grow does not.
func _growth() -> bool:
	var guard := _unit(&"lone-hawthorn")
	_me.place(guard, 0)
	_me.slots[0].keywords.append(&"taunt")
	_me.place(_unit(&"widow-thimble"), 5)
	_me.hand.append(_unit(&"briar-king"))
	var heap := _me.heap(Links.Compost.HEAP)
	for i: int in 25:
		heap.add(&"hedge-knight", 1)
	_refresh()
	_drag_hand(0)
	_move(5)
	assert(_shows([0], "Gain +24/+24"))
	assert(_game._links._detail.words == "Grow at fight start.")
	_screen._input.release(_screen._pointer)
	_screen.settle()
	assert(Links._given(guard) == 2)
	_me.hand.append(_unit(&"air-marshal"))
	_me.hand.append(_unit(&"blackberry-sprawl"))
	_refresh()
	var before := ViewAdapter.recruit_state(_game.flow)
	_drag_hand(2)
	_move(0)
	assert(_shows([]))  # Another Briar can keep the gift.
	_screen._input.focus_lost()
	_screen.settle()
	_screen._pointer = _screen.slot_xy(0) + _screen.card_box() * 0.5
	_screen._input.press(_screen._pointer)
	_move(1)
	assert(_shows([]))  # Still in front.
	_move(4)
	assert(_shows([0], "Lose +24/+24"))
	_screen._pointer = _screen.shop_xy(1) + _screen.card_box() * 0.5
	assert(_screen._input.move(_screen._pointer))
	assert(_shows([0], "Lose +24/+24") and _game._links._drop == Links.SELL)
	_screen._pointer.y = _screen.geom("sill") + 40
	assert(_screen._input.move(_screen._pointer))
	assert(_shows([0], "Lose +24/+24") and _game._links._drop == Links.TO_HAND)
	_screen._input.focus_lost()
	_screen.settle()
	assert(_shows([]))
	_drag_hand(1)
	_move(5)
	assert(_shows([0], "Lose +24/+24"))  # Taking the King out instead.
	_move(0)
	assert(_shows([0], "Lose +24/+24") and _game._links._cue.loss)
	_toggle()
	assert(_shows([]) and _screen.is_holding())
	_toggle()
	assert(_shows([0], "Lose +24/+24"))
	assert(ViewAdapter.recruit_state(_game.flow) == before and heap.size() == 25)
	_screen._input.release(_screen._pointer)
	_screen.settle()
	assert(_shows([]) and _me.hand[1] == guard and Links._given(guard) == 0)
	assert(_me.board[0].has_mechanic(&"taunt") and Links._given(_me.board[0]) == 0)
	return true


func _drag_hand(index: int) -> void:
	var hand := _screen.node_for("hand", index)
	_screen._pointer = hand.get_transform() * Vector2(hand.size.x * 0.5, 45)
	_screen._input.press(_screen._pointer)
	assert(_screen._input._press.index == index and _screen._input._press.kind == "hand")


func _drag_board(index: int) -> void:
	_screen._pointer = _screen.slot_xy(index) + _screen.card_box() * 0.5
	_screen._input.press(_screen._pointer)
	assert(_screen._input._press.index == index and _screen._input._press.kind == "board")


func _carried(up: bool) -> Vector2i:
	var card := _screen._input._carry.node as GlassCard
	var values := Vector2i(card.attack, card.health)
	for disc in _game._links._carried:
		assert(disc.is_visible_in_tree() and disc.get_parent() == card)
		assert(disc.up == up and disc.golden == card.golden)
		assert(disc.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		assert(disc.position.y > card.size.y / 2)
		values[0 if disc.position.x < card.size.x / 2 else 1] = disc.value
	return values


func _displaced() -> Vector2i:
	var links := _game._links
	var face := links._exchange
	var origin: int = _screen._input._press.index
	var other := _screen.node_for("board", links._drop) as GlassCard
	assert(face != null and face.is_visible_in_tree() and not other.visible)
	var lift := _screen.slot_xy(origin) - face.position
	assert(lift.x == 0 and lift.y >= 0 and lift.y <= face.size.y * CardCarry.RISE)
	assert(face.size == _screen.card_box())
	assert(face.art == other.art and face.golden == other.golden)
	assert(face.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	assert(_screen._input._carry.node.is_visible_in_tree())
	for target: Dictionary in _screen._targets:
		assert(target.get("node") != face)
	return Vector2i(face.attack, face.health)


## 328 / 3616, turn 12. The Hedge and the slot change the same swap.
func _renown() -> bool:
	var hawthorn := _unit(&"lone-hawthorn", true)
	_me.place(hawthorn, 0)
	_me.place(_unit(&"wing-commander"), 3)
	_me.place(_unit(&"the-old-hedge"), 6)
	_me.slots[1].renown = 9
	_me.slots[4].renown = 16
	_me.slots[3].renown = 16
	_refresh()
	var links := _game._links
	var before := ViewAdapter.recruit_state(_game.flow)
	var uid := _game.flow.session._next_uid
	_drag_board(0)
	var card := _screen._input._carry.node as GlassCard
	_move(1)
	assert(_shows([]) and links._order.visible and _carried(true) == Vector2i(21, 53))
	assert(links._exchange == null)
	_move(3)
	assert(_shows([3], "Root 1 moves") and links._cue.lost == [0] and not links._order.visible)
	var totals := _carried(true)
	assert(totals == Vector2i(28, 60) and Vector2i(card.attack, card.health) == Vector2i(12, 44))
	_toggle()
	assert(_shows([]) and links._carried.is_empty() and card.is_held())
	assert(links._exchange == null and _screen.node_for("board", 3).visible)
	_toggle()
	assert(_shows([3], "Root 1 moves") and _carried(true) == totals)
	_move(0)
	assert(_shows([]) and links._carried.is_empty() and not links._order.visible)
	assert(links._exchange == null and _screen.node_for("board", 3).visible)
	_move(3)
	assert(_shows([3], "Root 1 moves") and _carried(true) == totals)
	_screen._pointer = _screen.slot_xy(0) - Vector2(40, 0)
	assert(_screen._input.move(_screen._pointer))
	assert(_shows([]) and links._carried.is_empty())
	assert(links._exchange == null and _screen.node_for("board", 3).visible)
	_screen._input.release(_screen._pointer)
	_screen.settle()
	assert(ViewAdapter.recruit_state(_game.flow) == before and _game.flow.session._next_uid == uid)
	_drag_board(0)
	_move(3)
	assert(_shows([3], "Root 1 moves") and _carried(true) == totals)
	_screen._input.release(_screen._pointer)
	_screen.settle()
	assert(_shows([]) and links._carried.is_empty())
	assert(_me.board[3] == hawthorn and hawthorn.has_mechanic(Links.ROOT))
	assert(Vector2i(hawthorn.attack(), hawthorn.health()) == totals)
	_drag_board(3)
	_move(4)
	assert(_shows([]) and _carried(true) == totals and links._carried[0].steady)
	_move(1)
	assert(_shows([]) and links._order.visible and _carried(false) == Vector2i(21, 53))
	_screen._input.focus_lost()
	_screen.settle()
	assert(_shows([]) and links._carried.is_empty())
	card = _screen.node_for("board", 3) as GlassCard
	assert(Vector2i(card.attack, card.health) == totals)
	return true


## The board from 230/2840 after three purchases on turn 13. A newly protected
## slot must agree with the aura after release, whichever card the player lifts.
func _hedge_swap() -> bool:
	_me.place(_unit(&"bitter-toad"), 0)
	_me.place(_unit(&"tourney-champion"), 1)
	_me.place(_unit(&"thimble-sentinel"), 2)
	_me.place(_unit(&"parish-standard-bearer"), 3)
	_me.place(_unit(&"parish-standard-bearer", true), 4)
	_me.place(_unit(&"parish-standard-bearer"), 5)
	_me.place(_unit(&"the-old-hedge"), 6)
	_refresh()
	var before := ViewAdapter.recruit_state(_game.flow)
	var uid := _game.flow.session._next_uid
	var links := _game._links
	assert(Links.preview(_game.flow, {}, "board", 6, 4).is_empty())
	_drag_board(6)
	_move(5)
	assert(_shows([1], "Root 1 moves") and links._cue.lost == [3])
	_move(4)
	assert(_shows([0, 1], "Root 1 moves") and links._cue.lost == [2, 3])
	assert(links._detail.words == "No Compost yet.")
	_move(3)
	# The unit on the front right loses its Root and lands in the back right.
	assert(_shows([2, 6], "Lose Root 1") and links._cue.loss)
	_screen._input.focus_lost()
	_screen.settle()
	assert(_shows([]) and not _me.heaps.has(Links.Compost.HEAP))
	assert(ViewAdapter.recruit_state(_game.flow) == before and _game.flow.session._next_uid == uid)
	_me.heap(Links.Compost.HEAP).add(&"hedge-knight", 1)
	_refresh()
	_drag_board(4)
	_move(5)
	assert(_shows([]) and links._order.visible)
	_move(6)
	assert(_shows([0, 1], "Root 1 moves") and links._cue.lost == [2, 3])
	assert(links._detail.words == "1 Compost per return." and not links._order.visible)
	_toggle()
	assert(_shows([]) and not links._order.visible)
	_toggle()
	assert(_shows([0, 1], "Root 1 moves") and links._cue.lost == [2, 3])
	_screen._input.release(_screen._pointer)
	_screen.settle()
	assert(_shows([]) and _me.board[4].has_mechanic(Links.HEDGE) and _me.board[6].golden)
	for ally: Unit in _me.board_units():
		assert(ally.has_mechanic(Links.ROOT) == (ally.slot in [0, 1]))
	assert(_me.heap(Links.Compost.HEAP).size() == 1)
	return true


func _overlap() -> bool:
	_me.place(_unit(&"blackthorn-sapling"), 0)
	_me.place(_unit(&"bitter-toad"), 1)
	_me.place(_unit(&"hawthorn-warden"), 2)
	_me.place(_unit(&"bitter-toad"), 3)
	_me.place(_unit(&"the-old-hedge"), 4)
	_me.place(_unit(&"the-old-hedge", true), 5)
	_me.place(_unit(&"group-captain"), 6)
	_refresh()
	_drag_board(4)
	_move(5)
	assert(_shows([]))  # Exchanging two Hedges changes no costs.
	_move(6)
	# Sapling keeps its own Root. The other Hedge still covers the first Toad.
	assert(_shows([3], "Gain Root 1") and _game._links._cue.lost == [])
	_screen._input.focus_lost()
	_screen.settle()
	_drag_board(5)
	_move(3)
	assert(_shows([2], "Lose Root 1") and _game._links._cue.loss)
	assert(_game._links._detail.words == "Back to Root 2.")
	_screen._input.focus_lost()
	_screen.settle()
	var warden := _me.board[2]
	var toad := _me.board[3]
	_drag_board(3)
	_move(2)
	assert(_shows([2], "Root 1 moves") and _game._links._cue.lost == [3])
	_screen._input.release(_screen._pointer)
	_screen.settle()
	assert(_me.board[2] == toad and _me.board[3] == warden)
	assert(_screen.state.board[2].amounts.thorn_root == 1)
	assert(_screen.state.board[3].amounts.thorn_root == 2)
	return true


func _stacked() -> bool:
	var berry := _unit(&"blackberry-sprawl")
	_me.place(berry, 0)
	_me.place(_unit(&"lone-hawthorn"), 1)
	_me.place(_unit(&"ivy-climber"), 4)
	_me.place(_unit(&"briar-king", true), 5)
	_me.board[5].worked_this_turn = true
	_refresh()
	assert(Links.leaving(_game.flow, _screen.state, 5, Links.SELL).is_empty())
	assert(not _me.heaps.has(Links.Compost.HEAP))
	for i: int in 10:
		_me.heap(Links.Compost.HEAP).add(&"hedge-knight", 1)
	_refresh()
	assert(Links._given(berry) == 5)
	assert(Links.leaving(_game.flow, _screen.state, 5, Links.TO_HAND).is_empty())
	_screen._pointer = _screen.slot_xy(5) + _screen.card_box() * 0.5
	_screen._input.press(_screen._pointer)
	_screen._pointer = _screen.shop_xy(1) + _screen.card_box() * 0.5
	assert(_screen._input.move(_screen._pointer))
	assert(_shows([0, 1], "Lose +20/+20 each"))
	_screen._input.release(_screen._pointer)
	_screen.settle()
	assert(_shows([]) and _me.board[5] == null)
	assert(Links._given(berry) == 1)  # Ivy stays. The Berry's printed Grow is separate.
	assert(Links.Compost.total(berry.hooks(), Links.GROW, &"amount") == 3)
	return true


## 183 / 2464, turn 7. Two Lancers, one of them protected by a Shield-bearer.
func _sortie() -> bool:
	_me.gold = 14
	_me.shop_units[0] = &"squadron-leader"
	_me.place(_unit(&"hedge-lancer"), 0)
	_me.place(_unit(&"hedge-knight", true), 1)
	_me.place(_unit(&"hedge-lancer"), 2)
	_me.place(_unit(&"old-campaigner"), 3)
	_me.place(_unit(&"hayloft-aunt"), 4)
	_me.place(_unit(&"gleaner"), 5)
	_me.place(_unit(&"sett-shield-bearer"), 6)
	_me.slots[6].renown = 4
	_me.board[4].worked_this_turn = true
	_refresh()
	assert(Links.preview(_game.flow, _screen.state, "shop", 0, 4).is_empty())
	_me.board[4].worked_this_turn = false
	_refresh()
	var links := _game._links
	_offer(0)
	assert(_shows([0, 1, 2, 3], "Can gain Sortie"))
	_screen._input.press(_screen._pointer)
	_move(4)
	assert(_shows([0, 1], "Can gain Sortie") and _totals().is_empty())
	assert(links._front_order == null)
	assert(links._detail.words == "Buy, then swap from hand.")
	_screen._input.release(_screen._pointer)
	_screen.settle()
	assert(_me.hand[0].has_mechanic(Links.LEADER) and not _me.board[0].has_mechanic(Links.SORTIE))
	var before := ViewAdapter.recruit_state(_game.flow)
	var uid := _game.flow.session._next_uid
	_drag_hand(0)
	_move(6)
	assert(_shows([2, 3], "Gain Sortie · +3 Attack"))
	assert(_front([2, 3]))
	assert(_totals() == {"2:attack": 9, "2:health": 12, "3:attack": 9, "3:health": 9})
	_move(3)
	assert(_shows([]) and not links._front_order.visible)
	_move(4)
	assert(_shows([0, 1], "Gain Sortie · +3 Attack"))
	assert(_front([0, 1]))
	assert(_totals() == {"0:attack": 9, "1:attack": 7})
	_toggle()
	assert(_shows([]) and not links._front_order.is_visible_in_tree())
	_toggle()
	assert(_shows([0, 1], "Gain Sortie · +3 Attack"))
	assert(_front([0, 1]))
	assert(ViewAdapter.recruit_state(_game.flow) == before and _game.flow.session._next_uid == uid)
	_screen._input.release(_screen._pointer)
	_screen.settle()
	assert(_shows([]) and _me.board[0].attack() == 9 and _me.board[1].attack() == 7)
	_drag_board(5)  # Exchange with the Leader by lifting its neighbour.
	_move(6)
	assert(_shows([]) and links._order.visible)
	_move(4)
	assert(_shows([2], "Sortie moves") and links._cue.lost == [0])
	assert(_front([1, 2]))  # The Knight keeps Sortie.
	assert(_totals() == {"0:attack": 6, "2:attack": 9} and not links._order.visible)
	_screen._input.release(_screen._pointer)
	_screen.settle()
	for ally: Unit in _me.board_units():
		assert(ally.has_mechanic(Links.SORTIE) == (ally.slot in [1, 2]))
	_drag_board(2)
	_move(0)
	assert(_shows([2], "Sortie moves") and links._cue.lost == [0])
	assert(_front([1, 2]))
	assert(_carried(false).x == 6)
	_screen._input.focus_lost()
	_screen.settle()
	return true


## One Bad Apple, turn 7. Either end of the swap should mark the Raider's
## landing slot. The Berserker already has Overrun of its own.
func _overrun() -> bool:
	var raider := _unit(&"wheat-raider")
	_me.place(_unit(&"ironhide-berserker"), 0)
	_me.place(_unit(&"greatsword-bearer"), 1)
	_me.place(_unit(&"hedge-lancer"), 2)
	_me.place(raider, 4)
	_me.slots[1].renown = 3
	_refresh()
	var before := ViewAdapter.recruit_state(_game.flow)
	var links := _game._links
	_drag_board(1)
	_move(4)
	assert(_shows([1], "Gain Overrun") and links._cue.lost == [])
	assert(links._detail.words == "Excess spills to the next foe.")
	var projected_raider := _displaced()
	var projected_bearer := _carried(false)
	var preview := links._exchange
	assert(_shows([1], "Gain Overrun") and preview == links._exchange)
	_move(2)
	assert(_shows([]) and links._order.visible)
	assert(not preview.is_inside_tree() and _screen.node_for("board", 4).visible)
	assert(_displaced().x == _me.board[2].attack() + 3)
	_screen._input.focus_lost()
	assert(links._exchange == null and _screen.node_for("board", 2).visible)
	_screen.settle()
	assert(ViewAdapter.recruit_state(_game.flow) == before)
	_drag_board(4)
	_move(1)
	assert(_shows([1], "Gain Overrun") and not links._order.visible)
	var totals := _carried(true)
	assert(totals == projected_raider and projected_bearer == _displaced())
	_screen._input.release(_screen._pointer)
	# The displaced card stays where it appeared, even before the landing tween.
	assert(links._exchange == null and _screen.node_for("board", 4).visible)
	assert(_screen.node_for("board", 4).position == _screen.slot_xy(4))
	assert(projected_bearer == Vector2i(_me.board[4].attack(), _me.board[4].health()))
	_screen.settle()
	assert(_shows([]) and _me.board[1] == raider and raider.has_mechanic(Links.OVERRUN))
	assert(totals == Vector2i(raider.attack(), raider.health()))
	_drag_board(1)
	_move(2)
	assert(_shows([1], "Overrun moves") and links._cue.lost == [2])
	_move(4)
	assert(_shows([4], "Lose Overrun") and links._cue.loss)
	_screen._input.focus_lost()
	_screen.settle()
	_me.place(_unit(&"greatsword-bearer"), 5)
	_refresh()
	_drag_board(4)
	_move(6)
	# The second Bearer covers both 1 and 2. Slot 0 keeps printed Overrun.
	assert(_shows([]) and links._order.visible)
	_screen._input.release(_screen._pointer)
	_screen.settle()
	for slot: int in [0, 1, 2]:
		assert(_me.board[slot].has_mechanic(Links.OVERRUN))
	return true


## The Mouse's thread can already draw a copy. Only one face should show.
func _gift_exchange() -> bool:
	_me.place(_unit(&"hedgerow-scout"), 0)
	_me.place(_unit(&"needle-sister"), 1)
	_me.place(_unit(&"harvest-piper"), 4)
	_refresh()
	var actions: Array = _screen.state.legal_actions
	_screen.state.legal_actions = []
	_drag_board(4)
	_move(1)
	_game._guide._sync()
	assert(_shows([]) and _game._links._exchange == null)
	assert(_screen.node_for("board", 1).visible)
	assert(not (_game._guide._gift.get_node("SwapGhost") as GlassCard).is_visible_in_tree())
	_screen._input.focus_lost()
	_screen.settle()
	_screen.state.legal_actions = actions
	_game._guide._sync()
	_drag_board(4)
	_move(1)
	_game._guide._sync()
	assert(_shows([]) and _game._guide._gift != null)
	var older := _game._guide._gift.get_node("SwapGhost") as GlassCard
	assert(not older.is_visible_in_tree() and _displaced().x == _me.board[1].attack())
	# A fast release onto a different slot wins over the last rendered hint.
	_move(3)
	_screen._input.release(_screen._pointer)
	assert(_game._links._exchange == null and _screen.node_for("board", 1).visible)
	assert(_screen.node_for("board", 1).position == _screen.slot_xy(1))
	_screen.settle()
	_game._guide._sync()
	assert(_game._guide._gift == null and _me.board[3].def.id == &"harvest-piper")
	return true


## A Guard post and its Renown belong to the seat. Verify the first instant
## of a reverse drop as well as the formation after the keeper settles.
func _post_exchange() -> bool:
	var raider := _unit(&"wheat-raider", true)
	var bearer := _unit(&"greatsword-bearer")
	_me.place(bearer, 1)
	_me.place(raider, 4)
	_me.slots[1].keywords.assign([&"pigeon_guard_post", &"taunt"])
	_me.slots[1].renown = 6
	_refresh()
	var links := _game._links
	var hash_before := RecordState.state_hash(_game.flow.session)
	_drag_board(1)
	_move(4)
	assert(_shows([1], "Gain Overrun"))
	assert(links._exchange.has_node("GuardShoulders"))
	var projected := _displaced()
	assert(projected == Vector2i(raider.attack(), raider.health()) + Vector2i(6, 6))
	_toggle()
	assert(_shows([]) and links._exchange == null and _screen.node_for("board", 4).visible)
	_move(1)
	_move(4)
	assert(_shows([]) and links._exchange == null and _screen._input._dragging)
	_toggle()
	assert(_shows([1], "Gain Overrun") and _displaced() == projected)
	var at := links._exchange.position
	assert(RecordState.state_hash(_game.flow.session) == hash_before)
	_screen._input.release(_screen._pointer)
	var seated := _screen.node_for("board", 1) as GlassCard
	assert(links._exchange == null and seated.is_visible_in_tree() and seated.position == at)
	assert(Vector2i(seated.attack, seated.health) == projected)
	_screen.settle()
	assert(seated.position == _screen.slot_xy(1) and _me.board[1] == raider)
	assert(raider.has_mechanic(&"taunt") and not bearer.has_mechanic(&"taunt"))
	_drag_board(4)
	_move(1)
	assert(_shows([4], "Lose Overrun"))
	assert(not links._exchange.has_node("GuardShoulders"))
	assert(_displaced() == projected - Vector2i(6, 6))
	_screen._input.focus_lost()
	_screen.settle()
	assert(links._exchange == null and seated.is_visible_in_tree())
	return true


func _front(flying: Array, idle: Array = []) -> bool:
	var panes := _game._links._front_order
	assert(panes.is_visible_in_tree() and panes.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	assert(panes.get_rect().position.x > _screen.slot_xy(3).x + _screen.card_box().x)
	assert(panes.get_rect().end.x < RecruitTips.window_rect(true).end.x)
	for i: int in GlassScreen.FRONT_SLOTS:
		var number := panes._numbers[i]
		assert(number.visible == (i not in idle) and number.words == str(i + 1))
		assert((panes._row[i] == Links.Front.FLYING) == (i in flying))
	return true


func _leaders() -> bool:
	_me.place(_unit(&"wing-commander"), 0)
	_me.place(_unit(&"hedge-lancer"), 1)
	_me.place(_unit(&"hedge-lancer"), 2)
	_me.place(_unit(&"squadron-leader"), 4)
	_me.place(_unit(&"squadron-leader", true), 5)
	_refresh()
	assert(_me.board[1].attack() == 15)
	_drag_board(4)
	_move(5)
	assert(_shows([0, 2], "Keep Sortie"))
	assert(_totals() == {"0:attack": 14, "2:attack": 9})
	_move(3)
	# Printed Sortie on the Commander. The other Leader still covers slot 1.
	assert(_shows([0, 1], "Keep Sortie · -3 Attack"))
	assert(_totals() == {"0:attack": 8, "1:attack": 12})
	_screen._input.focus_lost()
	_screen.settle()
	_drag_board(5)
	_move(3)
	assert(_shows([2], "Lose Sortie · -6 Attack") and _game._links._cue.loss)
	assert(_totals() == {"1:attack": 9, "2:attack": 6})
	_screen._pointer.y = _screen.geom("sill") + 40
	assert(_screen._input.move(_screen._pointer))
	assert(_shows([2], "Lose Sortie · -6 Attack"))
	_screen._input.release(_screen._pointer)
	_screen.settle()
	assert(_me.board[1].attack() == 9 and _me.board[1].has_mechanic(Links.SORTIE))
	assert(_me.board[2].attack() == 6 and not _me.board[2].has_mechanic(Links.SORTIE))
	# A new recipient can go straight from the shop into an open slot.
	_me.remove_from_board(_me.board[1])
	_me.shop_units[0] = &"hedge-lancer"
	_me.gold = 10
	_refresh()
	_offer(0)
	_screen._input.press(_screen._pointer)
	_move(1)
	assert(_shows([1], "Gain Sortie · +3 Attack"))
	assert(_front([0, 1], [3]))  # Include printed Sortie, leave an empty slot dark.
	_screen._input.release(_screen._pointer)
	_screen.settle()
	assert(_me.board[1].attack() == 9 and _me.board[1].has_mechanic(Links.SORTIE))
	_me.place(_unit(&"needle-pikeman"), 3)
	_refresh()
	_drag_hand(0)
	_move(6)
	assert(_shows([2, 3], "Gain Sortie · +6 Attack"))
	# The Pikeman can't attack. Every eligible ally has Sortie, so omit the comparison.
	assert(not _game._links._front_order.is_visible_in_tree())
	_screen._input.focus_lost()
	_screen.settle()
	return true
