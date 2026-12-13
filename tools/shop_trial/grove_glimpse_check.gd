extends "res://tools/shop_trial/grove_rival_check.gd"
## Ordinary openings. A formation choice, a reserve sighting and an outnumbered rival.

const Glimpse := preload("res://tools/shop_trial/grove_glimpse.gd")
const ShopSoundCheck := preload("res://tools/shop_trial/grove_shop_sound_check.gd")


func _run() -> void:
	_history_checks()
	_reserve_checks()
	_guard_checks()
	_relief_checks()
	Sound.table = {}
	add_child(_app)
	_app._turn = 1
	_app.content = App.Trial.content_for(App.Trial.SHIFT)
	_app._active_field = App.Field.new()
	assert(_app._active_field.generate(_app.content, App.Trial.SHIFT, 1824) == "")
	var flow := _app._active_field.match_game(_app.content, App.Trial.SHIFT, 103)
	_app._begin(flow, false)
	_game = _app.screen as Game
	var screen := _game.recruit
	var session := flow.session
	var panel := _game._glimpse
	screen.settle()
	await _dwell(_next())
	assert(not panel.visible and screen._tips.tip.visible)
	_move(Vector2.ZERO)
	_game.autoplay = true
	while session.round_number < 7 and _app.screen == _game:
		await get_tree().process_frame
	_game.autoplay = false
	var seat := session.opponent_of(0)
	assert(seat == 7 and session.round_number == 7)
	var saved := session.fights.duplicate(true)
	var before := ViewAdapter.recruit_state(flow)
	var target := _next()
	var other: Control
	for row: Dictionary in screen.targets_of("player"):
		if row.card.you:
			other = row.node
	screen.settle()
	_move(Vector2.ZERO)
	await _frames(16)
	assert(not panel.visible and _game._rival.visible)
	await _snap("idle")
	var here := target.get_global_rect().get_center()
	_move(here)
	await _frames(2)
	assert(not panel.visible and screen._tips.tip.visible)
	await _dwell(target)
	assert(panel.is_visible_in_tree() and screen._tips.hot == target)
	assert(panel._fact.card.id == "hedge-knight" and panel._fact.card.attack == 5)
	assert(panel.find_child("GuardShoulders", true, false) != null)
	assert(panel._fact.card.health == 8 and panel._fact.detail == "Hit back for 6, then 7.")
	var plate := screen._tips.tip.get_child(0) as Control
	assert((plate.get_child(0) as GlassText).words == flow.name_of(seat))
	assert(not panel.get_global_rect().intersects(plate.get_global_rect()))
	assert(panel.get_rect().end.x < screen.slot_xy(0).x)
	for child: Control in panel.get_children():
		assert(Rect2(Vector2.ZERO, panel.size).encloses(child.get_rect()))
	assert(before.board[2].attack == 8 and before.board[2].health == 7)
	assert(before.board[0].attack == 5 and before.board[0].health == 6)
	await _snap("glimpse")
	_key(KEY_H)
	await _frames(2)
	assert(not panel.visible and screen._tips.tip.visible)
	_key(KEY_H)
	await _dwell(other)
	assert(not panel.visible and screen._tips.tip.visible and screen._tips.hot == other)
	await _dwell(target)
	assert(panel.visible)
	_move(screen.node_for("board", 2).get_global_rect().get_center())
	await _frames(3)
	assert(not panel.visible and screen._tips.tip.visible)
	await _snap("prophet")
	assert(session.fights == saved and before == ViewAdapter.recruit_state(flow))
	_move(Vector2.ZERO)
	await _frames(3)
	var from := screen.node_for("board", 2).get_global_rect().get_center()
	var to := screen.node_for("board", 0).get_global_rect().get_center()
	_move(from)
	_mouse(from, true)
	_move(here)
	await _frames(25)
	assert(screen.is_holding() and not panel.visible)
	_move(to)
	await _frames(6)
	_mouse(to, false)
	screen.settle()
	await _frames(7)
	assert(flow.human().board[0].def.id == &"prophet-of-the-dust")
	_move(Vector2.ZERO)
	await _frames(8)
	await _snap("swap")
	assert(flow.turns[6].size() == 1)
	_game.autoplay = true
	_game.request({"type": "end_turn"})
	_game.autoplay = false
	assert(flow.outcomes[7] == "You dealt 8 damage")
	await _rematch_check(flow)
	await _reserve_hover()
	await _fury_scout()
	_app.screen = null
	await ShopSoundCheck.close_match(_game)
	print("PASS: last fight, H, drag, history, rematch, reserve and outnumbered rival")
	get_tree().quit()


func _reserve_hover() -> void:
	_move(Vector2.ZERO)
	_app._active_field = App.Field.new()
	assert(_app._active_field.generate(_app.content, App.Trial.SHIFT, 1840) == "")
	var flow := _app._active_field.match_game(_app.content, App.Trial.SHIFT, 105)
	_app._begin(flow, true)
	_game = _app.screen as Game
	while flow.session.round_number < 8 and _app.screen == _game:
		await get_tree().process_frame
	_game.autoplay = false
	assert(flow.session.round_number == 8 and flow.session.opponent_of(0) == 3)
	_game.recruit.settle()
	await _dwell(_next())
	var panel := _game._glimpse
	assert(panel.visible and panel._fact.card.id == "territorial" and panel._fact.card.from_hand)
	assert(panel.find_child("GuardShoulders", true, false) == null)
	assert(panel._fact.card.attack == 14 and panel._fact.card.health == 18)
	assert(panel._fact.line == "Came from hand." and panel._fact.detail == "Attacked for 14.")
	for child: Control in panel.get_children():
		assert(Rect2(Vector2.ZERO, panel.size).encloses(child.get_rect()))
	await _snap("reserve")


## Turn 6 of 524. Count our board again after a move, but keep the rival's
## previous fight fixed, even after filling our seventh place with a Squire.
func _fury_scout() -> void:
	_move(Vector2.ZERO)
	_app._active_field = App.Field.new()
	assert(_app._active_field.generate(_app.content, App.Trial.SHIFT, 5192) == "")
	var flow := _app._active_field.match_game(_app.content, App.Trial.SHIFT, 524)
	var buyer := App.Field.Buyer.new()
	for turn: int in 4:
		flow.start_round()
		buyer.take_turn(flow.session, flow.human(), App.Field.Buyer.LEVELS)
		flow.finish_round()
	flow.start_round()
	for action: Dictionary in [
		{"type": "keepsake", "id": String(Keeps.SHELL)},
		{"type": "buy", "index": 0, "target": -1},
		{"type": "play", "hand": 0, "slot": 0, "swap": true},
		{"type": "buy", "index": 3, "target": -1},
		{"type": "play", "hand": 1, "slot": 1, "swap": true},
		{"type": "play", "hand": 1, "slot": 6},
		{"type": "end_turn"}
	]:
		assert(flow.act(action) == "")
	flow.finish_round()
	_app._begin(flow, false)
	_game = _app.screen as Game
	var panel := _game._rival
	_game.recruit.settle()
	await _frames(8)
	var recent := panel._recent.duplicate(true)
	assert(panel.visible and recent.card.id == "hedge-knight")
	assert(recent.fury == {"count": 6, "against": 7, "base": 2, "gain": 4})
	var words := _panel_words(panel)
	assert("Outnumbered 6 to 7." in words and "Fury gave +4 Attack instead of +2." in words)
	assert("Your count now · 7" in words)
	for step: Dictionary in [
		{"type": "to_hand", "slot": 6},
		{"type": "buy", "index": 0, "target": -1},
		{"type": "play", "hand": 2, "slot": 6},
		{"type": "move", "from": 6, "to": 3},
	]:
		_game.request(step)
		_game.recruit.settle()
		await _frames(5)
		assert(panel.visible and panel._recent == recent)
		var count := 7 if step.type == "move" else 6
		assert("Your count now · %d" % count in _panel_words(panel))


func _next() -> Control:
	for row: Dictionary in _game.recruit.targets_of("player"):
		if row.card.next:
			return row.node
	return null


func _dwell(over: Control) -> void:
	_move(over.get_global_rect().get_center())
	await _frames(3)
	# An unpaced headless frame need not advance the clock by a display frame.
	_game._glimpse._process(Glimpse.DWELL + 0.1)
	await _frames(2)


func _rematch_check(flow: App.Practice) -> void:
	var session := flow.session
	var seat := session.opponent_of(0)
	var panel := _game._glimpse
	var expected := Glimpse.last(session.fights, 8, seat, session.geometry)
	assert(not expected.is_empty() and session.round_number == 8)
	_game.recruit.settle()
	await _frames(3)
	assert(not panel.visible and _game._rival.visible)
	await _dwell(_next())
	assert(panel.visible and panel._fact == expected and not _game._rival.visible)
	_game._open_past_boards()
	assert(not panel.visible and _game.phase == GameController.Phase.PAST_BOARDS)
	_key(KEY_ESCAPE)
	assert(_game.phase == GameController.Phase.RECRUIT)
	await _dwell(_next())
	assert(panel.visible and panel._fact == expected)


func _history_checks() -> void:
	var geometry := BoardGeometry.standard()
	var starter := {"uid": 1, "slot": 0, "side": 1, "attack": 5, "health": 6, "keywords": []}
	var back := {
		"uid": 2,
		"slot": 4,
		"side": 1,
		"attack": 2,
		"health": 8,
		"keywords": ["badger_lend_health", "taunt"]
	}
	var pair := [1, 4]
	var start := {"type": "combat_start", "players": pair, "boards": [[], [starter, back]]}
	var events := [start, {"type": "combat_end"}]
	var played := {"round": 2, "players": pair, "events": events}
	var records := [played]
	assert(Glimpse.last(records, 3, 4, geometry).detail == "Lends Health.")
	back.slot = 6
	assert(Glimpse.last(records, 3, 4, geometry).card == starter)
	starter.keywords = ["taunt"]
	assert(Glimpse.last(records, 3, 4, geometry).line == "Only Guard up front.")
	assert(Glimpse.last(records, 3, 1, geometry).is_empty())
	assert(Glimpse.last(records, 3, Matchmaking.GHOST, geometry).is_empty())
	assert(Glimpse.last(records, 3, GameFlow.HUMAN, geometry).is_empty())
	assert(Glimpse.last(records, 2, 4, geometry).is_empty())
	assert(Glimpse.last(records, 4, 4, geometry).is_empty())
	pair[0] = Matchmaking.GHOST
	assert(Glimpse.last(records, 3, 4, geometry).is_empty())
	pair[0] = 1
	start.players = [4, 1]
	assert(Glimpse.last(records, 3, 4, geometry).is_empty())
	start.players = pair
	starter.side = 0
	assert(Glimpse.last(records, 3, 4, geometry).is_empty())
	starter.side = 1
	# Only a witnessed gain on this starter explains the count. A back-row
	# Squire was present but did not count, and a namesake can't supply the buff.
	starter.totals = {"badger_fury": {"fury": 1}}
	back.keywords = ["badger_squire"]
	start.outnumbered_by = [0, 1]
	var trigger := {"type": "trigger", "side": 1, "uid": 1, "mechanic": "badger_fury"}
	var buff := {"type": "buff", "side": 1, "uid": 1, "source_uid": 1, "attack": 7}
	events.insert(1, trigger)
	assert(not Glimpse.last(records, 3, 4, geometry).has("fury"))
	events.insert(2, buff)
	assert(Glimpse.last(records, 3, 4, geometry).fury.count == 1)
	for change: Dictionary in [{"source_uid": 2}, {"uid": 2}, {"side": 0}, {"attack": 9}]:
		events[2] = buff.merged(change, true)
		assert(not Glimpse.last(records, 3, 4, geometry).has("fury"))
	events[2] = buff
	start.outnumbered_by = [0, 0]
	assert(not Glimpse.last(records, 3, 4, geometry).has("fury"))
	events.pop_back()
	assert(Glimpse.last(records, 3, 4, geometry).is_empty())


func _reserve_checks() -> void:
	var entry := {"type": "reserve", "side": 1, "uid": 5, "from_hand": true}
	var attack := {"type": "attack", "side": 1, "uid": 5, "target_side": 0, "target_uid": 3}
	var hit := {
		"type": "damage", "side": 0, "uid": 3, "source_uid": 5, "amount": 8, "from_attack": true
	}
	var events := [entry, attack, hit]
	assert(Glimpse._reserve(events, 1, 8).detail == "Attacked for 8.")
	assert(Glimpse._reserve(events, 1, 9).is_empty())
	assert(Glimpse._reserve(events, 0, 8).is_empty())
	assert(Glimpse._reserve([attack, hit, entry], 1, 8).is_empty())
	assert(Glimpse._reserve([entry, attack, {"type": "death"}, hit], 1, 8).is_empty())
	entry.from_hand = false
	assert(Glimpse._reserve(events, 1, 8).is_empty())
	entry.from_hand = true
	hit.from_attack = false
	assert(Glimpse._reserve(events, 1, 8).is_empty())
	hit.from_attack = true
	hit.uid = 4  # Cleave
	assert(Glimpse._reserve(events, 1, 8).is_empty())
	hit.uid = 3
	var incoming := {"type": "attack", "side": 0, "uid": 3, "target_side": 1, "target_uid": 5}
	var trigger := {"type": "trigger", "uid": 5, "side": 1}
	assert(Glimpse._reserve([entry, incoming, trigger, hit], 1, 8).detail == "Hit back for 8.")
	var back := {"type": "return", "uid": 6, "from_uid": 5, "side": 1}
	attack.uid = 6
	hit.source_uid = 6
	assert(Glimpse._reserve([entry, back, attack, hit], 1, 8).is_empty())


func _guard_checks() -> void:
	var guards: Array[Dictionary] = [
		{"slot": 0, "uid": 8, "health": 29}, {"slot": 1, "uid": 9, "health": 30}
	]
	var fell := {"type": "death", "side": 1, "slot": 0, "uid": 8}
	var other := {"type": "death", "side": 1, "slot": 1, "uid": 9}
	var first := {"type": "reserve", "side": 1, "slot": 0, "uid": 15, "from_hand": true}
	var second := {"type": "reserve", "side": 1, "slot": 0, "uid": 16, "from_hand": true}
	var left := {"type": "death", "side": 1, "slot": 0, "uid": 15}
	var events := [fell, other, first, left, second]
	var fact := Glimpse._guard(events, 1, guards)
	assert(fact.card == guards[0] and fact.line == "2 Guards up front.")
	assert(fact.detail == "2 reserves took its place.")
	var third := second.merged({"slot": 1, "uid": 17}, true)
	assert(Glimpse._guard(events + [third], 1, guards) == fact)
	assert(Glimpse._guard([first, fell, second], 1, guards).card == guards[1])
	assert(Glimpse._guard([fell, first, first], 1, guards).card == guards[1])
	second.slot = 1
	fact = Glimpse._guard(events, 1, guards)
	assert(fact.card == guards[1] and fact.detail == "2 reserves joined in.")
	second.slot = 0
	second.side = 0
	assert(Glimpse._guard(events, 1, guards).card == guards[1])
	second.side = 1
	second.from_hand = false
	assert(Glimpse._guard(events, 1, guards).card == guards[1])


## 328 / 3616. Last turn's two calls filled different slots. A waiting card,
## a created unit, a return and another side's call can't supply the second.
func _relief_checks() -> void:
	var geometry := BoardGeometry.standard()
	var guard := {"slot": 1, "side": 1, "uid": 9, "attack": 5, "health": 30, "keywords": ["taunt"]}
	var pair := [2, 7]
	var start := {"type": "combat_start", "players": pair, "boards": [[], [guard]]}
	var one := {"type": "reserve", "side": 1, "slot": 1, "uid": 15, "from_hand": true}
	var two := {"type": "reserve", "side": 1, "slot": 0, "uid": 16, "from_hand": true}
	start.reserve = [[], [one, two]]
	var events := [start, one, {"type": "combat_end"}]
	var records := [{"round": 11, "players": pair, "events": events}]
	assert(Glimpse.last(records, 12, 7, geometry).detail == "")
	events.insert(2, two)
	assert(Glimpse.last(records, 12, 7, geometry).detail == "2 reserves joined in.")
	assert(Glimpse.last(records, 13, 7, geometry).is_empty())
	assert(Glimpse._relief([one, two, one], 1) == "2 reserves joined in.")
	for change: Dictionary in [{"uid": 15}, {"side": 0}, {"from_hand": false}, {"type": "return"}]:
		events[2] = two.merged(change, true)
		assert(Glimpse.last(records, 12, 7, geometry).detail == "")
	# An observed counterattack still tells us more about this Guard.
	var attack := {"type": "attack", "side": 0, "uid": 3, "target_side": 1, "target_uid": 9}
	var hit := {
		"type": "damage", "side": 1, "uid": 9, "source_uid": 3, "amount": 2, "from_attack": true
	}
	var reply := hit.merged({"side": 0, "uid": 3, "source_uid": 9, "amount": 6}, true)
	var exchange := [attack, hit, reply, one, two]
	assert(Glimpse._pick([guard], 1, exchange, geometry).detail == "Hit back for 6.")
	guard.keywords = []
	var lender := {"slot": 4, "side": 1, "uid": 4, "attack": 2, "keywords": ["badger_lend_health"]}
	assert(Glimpse._pick([guard, lender], 1, [one, two], geometry).detail == "Lends Health.")
	assert(Glimpse._pick([guard], 1, [one, two], geometry).detail == "2 reserves joined in.")
	attack.target_uid = 15
	reply.source_uid = 15
	var named := Glimpse._pick([guard], 1, [one, two, attack, reply], geometry)
	assert(named.card == one and named.detail == "Hit back for 6.")


func _snap(label: String) -> void:
	if OS.get_environment("CAPTURES").is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var file := OS.get_environment("CAPTURES").path_join(label + ".png")
	assert(get_viewport().get_texture().get_image().save_png(file) == OK)
