extends "res://tools/shop_trial/grove_shop_sound_check.gd"
## A real third shop with controlled offers. Drive the same pointer events as Play.

const FirstSpells := preload("res://src/table/first_spells.gd")
const Mail := preload("res://src/table/night_mail.gd")
const Pay := preload("res://src/table/hazard_pay.gd")

var _flow := Practice.new()
var _me: PlayerState
var _last_mark := ""


func _run() -> void:
	GameSettings.set_drop_by_middle(false, false)
	GameSettings.set_muted(true, false)
	_flow.content = Trial.content_for(Trial.SHIFT, true)
	_flow.game_seed = 100
	_flow.session = _flow.content.new_session(_flow.game_seed)
	Trial.install(_flow.session, Trial.SHIFT, true)
	_flow.keepsakes_enabled = true
	_me = _flow.human()
	for i: int in 2:
		_flow.start_round()
		_flow.finish_round()
	_me.tier = 3
	_start(_flow)
	_me.gold = 14
	_me.shop_units[2] = &"husk-sentry"
	_me.shop_spells[1] = FirstSpells.BURR_COAT
	_put(&"territorial", 0)
	_put(&"hedgerow-scout", 1)
	_put(&"sett-shield-bearer", 5)
	_flow.session.recruit.refresh_auras(_me)
	var stats := FirstSpells.swapped(_me.board[1].stats)
	await _cast(FirstSpells.ABOUT_TURN, "board", 1, "about-turn")
	assert(_me.board[1].has_mechanic(FirstSpells.SWAP))
	assert(_last_mark == "%d/%d" % [stats.attack(), stats.max_health()])
	await _cast(Pay.ID, "board", 0)
	assert(_me.board[0].has_mechanic(Pay.MARK))
	await _cast(FirstSpells.BURR_COAT, "board", 5)
	assert(_me.board[5].has_mechanic(FirstSpells.COAT) and _me.board[5].has_mechanic(&"taunt"))
	_miss(FirstSpells.BURR_COAT, "board", 5)
	_miss(FirstSpells.FALLOW, "board", 0)
	await _cast(FirstSpells.FALLOW, "slot", 2)
	assert(FirstSpells.MARK in _me.slots[2].keywords)
	_miss(FirstSpells.FALLOW, "slot", 2)
	_miss(Mail.ID, "board", 0)
	await _cast(Mail.ID, "shop", 2, "night-mail")
	assert(_me.shop_units[2] == PlayerState.NO_CARD and _me.hand.is_empty())
	assert(Mail.pending(_flow.session, _me)[0].id == &"husk-sentry")
	_move(Vector2.ZERO)
	await _frames(9)
	var receipt := _screen._stage.get_node("NightMail") as Control
	assert(receipt.visible and L1Layout.middle().encloses(receipt.get_rect()))
	assert(receipt.position.x > _screen.slot_xy(3).x + _screen.card_box().x)
	assert(not receipt.get_rect().intersects(_game._rival.get_rect()))
	await _capture("pending")
	# Save the other offer first. A hand cast needs only a play.
	var at := _center("spell", 1)
	_button(at, true, true)
	_button(at, false)
	_screen.settle()
	assert(_me.hand[0].def.id == FirstSpells.BURR_COAT)
	var gold := _me.gold
	var target := _center("board", 1)
	var hand := _center("hand", 0)
	_move(hand)
	_button(hand, true)
	_move(target)
	assert((_screen._board._drop_preview as GlassText).words == "Thorns %d" % FirstSpells.THORNS)
	_button(target, false)
	assert(_me.hand.is_empty() and _me.gold == gold and _me.board[1].has_mechanic(FirstSpells.COAT))
	await close_match(_game)
	_flow.finish_round()
	_flow.start_round()
	assert(_me.slots[2].renown == FirstSpells.RENOWN and _me.hand[0].def.id == &"husk-sentry")
	print("PASS: five market drags, four misses, a hand cast, Fallow and Night Mail delivery.")
	get_tree().quit()


func _put(id: StringName, slot: int) -> void:
	var session := _flow.session
	_me.place(session.new_unit(session.library.get_card(id), false), slot)


func _offer(id: StringName) -> Vector2:
	_me.shop_spells[0] = id
	_game._show_recruit("")
	_screen.settle()
	return _center("spell", 0)


func _miss(id: StringName, zone: String, index: int) -> void:
	var offer := _offer(id)
	var count := _flow.turns[-1].size()
	var uid := _flow.session._next_uid
	var before := _me.view()
	_drag(offer, _center(zone, index))
	assert(_me.view() == before and _flow.turns[-1].size() == count)
	assert(_flow.session._next_uid == uid and _screen._board._drop_preview == null)


func _cast(id: StringName, zone: String, index: int, shot := "") -> void:
	var offer := _offer(id)
	var target := _center(zone, index)
	var slot_target := id == Trial.Market.LateSpells.NURSE_LOG
	var value := _me.board[index].uid if zone == "board" and not slot_target else index
	var uid := _flow.session._next_uid
	var count := _flow.turns[-1].size()
	var shown := _screen.shown_count()
	var gold := _me.gold
	var cost: int = _screen.state.shop_spells[0].cost
	_move(offer)
	_button(offer, true)
	_move(target)
	await _frames(15)
	var label := _screen._board._drop_preview as GlassText
	assert(label != null and label.get_parent() == _screen.node_for(zone, index))
	_last_mark = label.words
	var panel := label.get_node("Words") as Control
	assert(L1Layout.middle().encloses(panel.get_global_rect()))
	assert(panel.get_global_rect().position.x > _screen.slot_xy(3).x + _screen.card_box().x)
	assert(_flow.session._next_uid == uid and _me.gold == gold)
	if not shot.is_empty():
		await _capture(shot)
	_button(target, false)
	_screen.settle()
	assert(_screen.shown_count() == shown + 1 and _screen._board._drop_preview == null)
	var gains := int(id == Trial.Market.LateSpells.HEDGE_TOLL)
	assert(_me.gold == gold - cost and _me.hand.size() == gains)
	assert(_flow.session._next_uid == uid + 1 + gains)
	assert(_flow.turns[-1].size() == count + 2)
	assert(_flow.turns[-1][-2] == {"type": "buy", "spell": true, "index": 0})
	assert(_flow.turns[-1][-1] == {"type": "play", "slot": -1, "hand": 0, "target": value})
	print("CAST ", id, " -> ", zone, " ", index, " with ", _last_mark)


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


func _capture(label: String) -> void:
	var path := OS.get_environment("CAPTURES")
	if path.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var capture := get_viewport().get_texture().get_image()
	assert(capture.save_png(path.path_join(label + ".png")) == OK)
