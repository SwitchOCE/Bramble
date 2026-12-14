extends Node
## A full game, ordinary shop input, and a retry in the same field.

const App := preload("res://src/table/trial.gd")
const Game := preload("res://src/table/trial_controller.gd")
const Rival := preload("res://src/table/grove_rival.gd")
const Results := preload("res://src/table/practice_result.gd")
const Keeps := preload("res://src/table/grove_keepsakes.gd")

var _app := App.new()
var _game: Game


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_history()
	_effects()
	_attacks()
	Sound.table = {}
	add_child(_app)
	_app._turn = 1
	_app.content = App.Trial.content_for(App.Trial.SHIFT)
	_first_attack()
	await _match(105, 1800, 12)
	await _match(104, 1832, 11)
	print("PASS: rival rewards, attacks, first attack, privacy, review, H, hover, drag and retry")
	get_tree().quit()


func _match(seed_value: int, field: int, stop: int) -> void:
	_move(Vector2.ZERO)
	_app._active_field = App.Field.new()
	assert(_app._active_field.generate(_app.content, App.Trial.SHIFT, field) == "")
	var flow := _app._active_field.match_game(_app.content, App.Trial.SHIFT, seed_value)
	_app._begin(flow, true)
	_game = _app.screen as Game
	var session := flow.session
	var seen := {}
	var first_scout := false
	var turn := -1
	for frame: int in 1000:
		if not is_instance_valid(_game) or _app.screen != _game or session.round_number > stop:
			break
		if turn != session.round_number:
			turn = session.round_number
			var seat := session.opponent_of(GameFlow.HUMAN)
			_game.autoplay = false
			_game.recruit.settle()
			await _frames(3)
			var panel := _game._rival
			var recent := Rival.Glimpse.last(session.fights, turn, seat, session.geometry)
			assert(panel._recent == recent)
			if seat < 0 or not seen.has(seat):
				var show_scout := not recent.is_empty() and flow.keepsake_offers().is_empty()
				assert(panel._index == -1 and panel.visible == show_scout)
				if panel.visible:
					var words := _panel_words(panel)
					assert("Up next" in words and flow.name_of(seat) in words)
					assert(panel.mouse_filter == Control.MOUSE_FILTER_IGNORE)
					assert(
						not words.any(func(line: String) -> bool: return line.begins_with("Review"))
					)
					if not first_scout:
						first_scout = true
						var state := ViewAdapter.recruit_state(flow)
						await _click(panel.get_global_rect().get_center())
						assert(_game.phase == GameController.Phase.RECRUIT)
						assert(ViewAdapter.recruit_state(flow) == state)
			else:
				var prior: int = seen[seat]
				assert(panel.visible and _game._past_boards[panel._index]["turn"] == prior)
				assert(panel.mouse_filter == Control.MOUSE_FILTER_STOP)
				var result_line := "Turn %d · %s" % [prior, flow.outcomes[prior]]
				var words := _panel_words(panel)
				assert(flow.name_of(seat) in words)
				if recent.is_empty() or not panel._fact.is_empty():
					assert("Review turn %d" % prior in words and result_line in words)
				else:
					assert("Review our fight · Turn %d" % prior in words)
				if prior < App.Practice.Choice.TURN and not panel._fact.is_empty():
					assert(panel._fact.id == Rival.ATTACKS and panel._fact.amount >= 3)
				if turn == stop:
					assert(prior == 7 and first_scout)
					if seed_value == 104:
						assert(seat == 4 and "Dame Hoolet" in words)
						_gate_warden(panel, words)
						await _marker(panel)
						break
					assert(
						panel._fact == {"id": Keeps.STANDARD, "unit": "territorial", "amount": 6}
					)
					assert("Their Territorial" in words and "borrowed 6 Attack." in words)
					assert(panel.has_node(String(Keeps.STANDARD)))
					await _inspect(panel, prior)
					break
			seen[seat] = turn
			_game.autoplay = true
		await get_tree().process_frame
	assert(is_instance_valid(_game) and turn == stop and not _game.autoplay)
	var last := _game._rival._index
	var fact := _game._rival._fact
	var clue := _game._rival._recent
	_game.autoplay = true
	for frame: int in 1000:
		if _app.screen is Results:
			break
		await get_tree().process_frame
	var result := _app.screen as Results
	assert(result != null)
	result.show_board(turn - 1)
	var retry := result._buttons.find_child("Button_Retry_turn_%d" % turn, true, false) as Control
	assert(retry != null)
	await _click(retry.get_global_rect().get_center())
	_game = _app.screen as Game
	_game.recruit.settle()
	await _frames(3)
	assert(_game._past_boards.size() == stop - 1 and _game._rival._index == last)
	assert(_game._rival.is_visible_in_tree() and _game._rival._fact == fact)
	assert(_game._rival._recent == clue)
	print("Retry on turn ", stop, " recalled ", fact)


func _panel_words(panel: Rival) -> Array[String]:
	var words: Array[String] = []
	assert(panel.size.x == 348)
	assert(panel.get_rect().end.x < _game.recruit.slot_xy(0).x)
	var card := panel.get_node_or_null("LastCard") as GlassCard
	var baseline := 0.0
	for child: Control in panel.get_children():
		assert(Rect2(Vector2.ZERO, panel.size).encloses(child.get_rect()))
		assert(child.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		if card != null and child != card:
			assert(not card.get_rect().grow(4).intersects(child.get_rect()))
		var label := child as GlassText
		if label != null:
			words.append(label.words)
			assert(label.position.x >= 12 and label.get_rect().end.x <= 336)
			# The two fonts have different leading. Check the actual baseline spacing.
			var at := label.position.y + label.baseline()
			assert(at >= baseline + label.font_px)
			baseline = at
			if label.words.begins_with("Turn ") or card != null and at < 145:
				assert(label.font_px >= 21 and label.scale.x >= 0.8)
	var last := panel._recent
	if "Up next" in words:
		assert(not last.is_empty() and card != null)
		var seen: Dictionary = last.card
		var unit := _app.content.library.get_card(StringName(str(seen.id)))
		assert(Rival.Glimpse.caption(last) in words and last.line in words)
		assert(unit.name.get_slice(",", 0) in words)
		assert(card.art == GlassPieces.art(CardArt.of(_app.content, str(seen.id))))
		assert(card.attack == seen.attack and card.health == seen.health)
		assert(card.golden == seen.get("golden", false))
		assert(card.has_node("GuardShoulders") == ("taunt" in seen.get("keywords", [])))
		assert(not last.detail or last.detail in words)
	else:
		assert(card == null)
	return words


func _gate_warden(panel: Rival, words: Array[String]) -> void:
	var fact := panel._fact
	assert(fact == {"id": Rival.ATTACKS, "unit": "gate-warden", "amount": 6, "uid": 9})
	assert("6 of your attacks" in words and "hit Gate Warden." in words)
	assert("Gate Warden" in words and "Hit back for 27, then 28." in words)
	var guard := panel.get_node("LastCard") as GlassCard
	assert(guard.attack == 26 and guard.health == 80 and guard.has_node("GuardShoulders"))
	var recent := panel._recent
	# Same-fight personal stories replace the scout, even with a valid recent card.
	panel._fill(4, panel._turn - 1)
	assert("Rematch" in _panel_words(panel))
	panel._recent = {}
	panel._fill(4, 7)
	assert("Rematch" in _panel_words(panel))
	# Synthetic stress cases. Keep the longest names and the fullest history in bounds.
	panel._recent = {
		"starters": 7,
		"card": {"id": "regimental-sergeant-major", "attack": 111, "health": 125, "golden": true},
		"line": "Their highest Attack.",
		"detail": ""
	}
	panel._fact = {"id": Rival.ATTACKS, "unit": "regimental-sergeant-major", "amount": 12}
	panel._fill(7, 7)
	words = _panel_words(panel)
	assert("Old Mother Mousewife" in words and "hit Regimental Sergeant Major." in words)
	var count := panel._count
	panel._count = 7
	panel._recent = {
		"starters": 7,
		"card": {"id": "hedge-knight", "attack": 4, "health": 16, "keywords": ["taunt"]},
		"line": "Only Guard up front.",
		"detail": "Took 3 attacks.",
		"fury": {"count": 6, "against": 7, "base": 2, "gain": 4}
	}
	panel._fill(7, 7)
	words = _panel_words(panel)
	assert("Your count now · 7" in words and "Review turn 7" in words)
	assert(panel.get_rect().position.y > _game.recruit.slot_xy(0).y)
	assert(panel.get_rect().end.y < _game.recruit.slot_xy(4).y + _game.recruit.card_box().y)
	panel._count = count
	panel._fact = fact
	panel._recent = recent
	panel._fill(4, 7)
	words = _panel_words(panel)
	assert("Gate Warden" in words and "Your count now · 7" not in words)


func _marker(panel: Rival) -> void:
	var last := panel.get_node("LastCard") as GlassCard
	await _click(last.get_global_rect().get_center())
	var screen := _game._past_screen
	var mark := screen._stage.get_node("Footnote") as Rival.Footnote
	var guard := screen.node_for("board", GlassScreen.BOARD_SLOTS + 1)
	assert(mark._center.is_equal_approx(guard.get_rect().get_center()))
	assert(mark.visible and mark.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	_move(guard.get_global_rect().get_center())
	await _frames(10)
	assert(screen._tips.tip.visible and not mark.visible)
	_move(Vector2.ZERO)
	await _frames(10)
	assert(mark.visible)
	_game._show_past_board(panel._index - 1)
	assert(not screen._stage.has_node("Footnote"))
	_key(KEY_ESCAPE)
	assert(_game.phase == GameController.Phase.RECRUIT)


func _first_attack() -> void:
	var game := _app.content.new_session(1)
	var player := game.player(GameFlow.HUMAN)
	var held := game.new_unit(game.library.get_card(&"war-drummer"), false)
	player.place(held, 4)
	var unit := {
		"id": "war-drummer",
		"uid": 8,
		"recruit_uid": held.uid,
		"attack": 18,
		"slot": 4,
		"side": 1,
		"keywords": []
	}
	var start := {"type": "combat_start", "boards": [[], [unit]]}
	var first := {
		"type": "attack",
		"side": 1,
		"slot": 0,
		"uid": 7,
		"out_of_turn": false,
		"target_side": 0,
		"target_uid": 1
	}
	var death := {"type": "death", "side": 1, "uid": 8}
	# A strike back dealt damage. An earlier summon with the same name died too.
	var events := [
		start,
		first,
		{"type": "summon", "side": 1, "id": unit.id, "uid": 11},
		{"type": "death", "side": 1, "uid": 11},
		{"type": "damage", "side": 0, "source_uid": 8, "uid": 2, "from_attack": true},
		death,
	]
	var fight := {"round": 4, "players": [3, 0], "events": events, "loser": 0}
	var fact := {"id": Rival.FELL, "unit": unit.id, "amount": 18, "uid": 8}
	assert(Rival.recall([fight], 3, 4, player) == fact)
	assert(Rival.recall([fight], 3, 5, player).is_empty())
	fight.loser = 3
	assert(Rival.recall([fight], 3, 4, player).is_empty())
	assert(Rival._missed(events.slice(0, -1), 1, player).is_empty())
	assert(Rival._missed([start, death, first], 1, player).is_empty())
	for extra: Dictionary in [
		{"type": "attack", "side": 1, "uid": 8, "slot": 4, "out_of_turn": true},
		{"type": "instead_of_attack", "side": 1, "uid": 8},
		{"type": "buff", "side": 1, "uid": 8, "attack": 21},
	]:
		assert(Rival._missed([start, first, extra, death], 1, player).is_empty())
	var back := {"type": "return", "side": 1, "uid": 10, "from_uid": 8}
	assert(Rival._missed(events + [back], 1, player).is_empty())
	death.standard_attack = 18
	assert(Rival._missed(events, 1, player).is_empty())
	death.erase("standard_attack")
	unit.keywords = ["taunt"]
	assert(Rival._missed(events, 1, player).is_empty())
	unit.keywords = []
	player.remove_from_board(held)
	for id: StringName in [&"war-drummer", &"hedgerow-scout", &"needle-pikeman"]:
		var other := game.new_unit(game.library.get_card(id), false)
		player.place(other, 4)
		if id != &"war-drummer":
			unit.id = id
			unit.recruit_uid = other.uid
		assert(Rival._missed(events, 1, player).is_empty())
		player.remove_from_board(other)


func _history() -> void:
	var loan := {
		"type": "stats",
		"side": 1,
		"mechanic": Keeps.STANDARD,
		"id": "private",
		"standard_attack": 10,
		"attack": 14
	}
	var mark := {"type": "death", "side": 0, "standard_attack": 5}
	var fights := [
		{"round": 1, "players": [0, 3], "events": [loan]},
		{"round": 4, "players": [3, 0], "events": [mark, loan]},
		{"round": 5, "players": [1, 3], "events": [loan]},
		{"round": 6, "players": [3, 0]},
		{"round": 8, "players": [0, 3]},
	]
	var boards := [{"turn": 1}, {"turn": 4}, {"turn": 6}, {"turn": 8}]
	assert(Rival.last_meeting(fights, boards, 3, 6) == 1)
	assert(Rival.last_meeting(fights, boards, 1, 6) == -1)
	assert(Rival.last_meeting(fights, boards, Matchmaking.GHOST, 6) == -1)
	assert(Rival.last_meeting(fights, [{"turn": 1}], 3, 6) == -1)
	assert(Rival.recall(fights, 3, 1) == {"id": Keeps.STANDARD, "unit": "private", "amount": 10})
	# Turn 4 has a mark for the rival but the only loan was ours. No older highlight.
	assert(Rival.recall(fights, 3, 4).is_empty())
	assert(Rival.recall(fights, 3, 5).is_empty() and Rival.recall(fights, 3, 6).is_empty())


func _effects() -> void:
	var horn := [
		{"type": "trigger", "side": 0, "uid": -1, "mechanic": Keeps.HORN},
		{"type": "summon", "side": 0, "id": "hopper", "source_uid": 12},
		{"type": "summon", "side": 0, "id": "hopper", "source_uid": 37},
		{"type": "summon", "side": 0, "id": "hopper", "source_uid": 12},
		{"type": "player_counter", "side": 0, "key": Keeps.TOTAL, "value": 6, "source_uid": 12}
	]
	assert(Rival._effect(horn, 0) == {"id": Keeps.HORN, "amount": 2})
	assert(Rival._effect(horn.slice(0, -1), 0).is_empty())
	var shell := [
		{"type": "reserve", "side": 0, "uid": 2, "id": "husk-sentry", "from_hand": true},
		{"type": "trigger", "side": 0, "uid": -1, "mechanic": Keeps.SHELL},
		{"type": "uses", "side": 0, "uid": 2, "key": Keeps.Locust.MOLT, "source_uid": -1}
	]
	assert(Rival._effect(shell, 0) == {"id": Keeps.SHELL, "unit": "husk-sentry"})
	assert(Rival._effect(shell.slice(1), 0).is_empty())
	var crest := [
		{"type": "trigger", "side": 1, "uid": -1, "mechanic": Keeps.CREST},
		{"type": "renown", "side": 1, "source_uid": -1, "amount": 2, "permanent": false}
	]
	assert(Rival._effect(crest, 1).is_empty())
	crest[1]["permanent"] = true
	assert(Rival._effect(crest, 1) == {"id": Keeps.CREST, "amount": 2})


func _strike(uid: int) -> Array:
	return [
		{"type": "attack", "side": 1, "uid": 2, "target_side": 0, "target_uid": uid},
		{"type": "damage", "side": 0, "uid": uid, "source_uid": 2, "from_attack": true, "amount": 1}
	]


func _attacks() -> void:
	var first := {"uid": 9, "id": "gate-warden", "health": 19}
	var other := {"uid": 10, "id": "gate-warden", "health": 30}
	var start := {"type": "combat_start", "boards": [[first, other], []]}
	var a := _strike(9)
	var b := _strike(10)
	var events := [start] + a + a + b + b
	# Same name, separate targets. An interrupted attack, Cleave, an extra hit
	# and a strike back cannot make either unit the focus of a third attack.
	(
		events
		. append_array(
			[
				a[0],
				{"type": "prevented", "side": 0, "uid": 9, "source_uid": 2},
				b[1],
				{"type": "damage", "side": 0, "uid": 9, "source_uid": 2, "from_attack": false},
				{"type": "attack", "side": 0, "uid": 9, "target_side": 1, "target_uid": 2},
				a[1],
			]
		)
	)
	assert(Rival._target(events, 0, false).is_empty())
	events.append_array(a)
	assert(Rival._target(events, 0, false).is_empty())
	first.health = 20
	assert(Rival._target(events, 0, false).amount == 3)
	assert(Rival._target(events + b, 0, false).is_empty())
	first.health = 19
	events.append_array(a)
	var old := {"round": 2, "players": [3, 0], "events": events}
	var fights := [
		old,
		{"round": 3, "players": [3, 1], "events": events},
		{"round": 4, "players": [3, 0], "events": [start] + a},
		{"round": 6, "players": [3, 0], "events": events}
	]
	var boards := [{"turn": 2}, {"turn": 4}, {"turn": 6}]
	assert(Rival.recall(fights, 3, 2).amount == 4)
	assert(Rival.recall(fights, 3, 3).is_empty())
	var latest := Rival.last_meeting(fights, boards, 3, 5)
	assert(latest == 1 and Rival.recall(fights, 3, 4).is_empty())
	var extra := {"type": "return", "side": 0, "uid": 11, "id": first.id, "health": 12}
	assert(Rival._target(events, 0, true).amount == 4)
	events += [extra] + _strike(11) + _strike(11)
	assert(Rival._target(events, 0, true).is_empty())
	assert(Rival._target(events, 0, false).amount == 4)


func _inspect(panel: Rival, prior: int) -> void:
	var before := ViewAdapter.recruit_state(_game.flow)
	var here := panel.get_global_rect().get_center() + Vector2(0, panel.size.y * 0.5 - 27)
	var expected := _game._past_boards[panel._index]
	await _click(here)
	assert(_game.phase == GameController.Phase.PAST_BOARDS)
	assert(_game._past_screen.state["turn"] == prior)
	assert(_game._past_screen.state["boards"] == expected["boards"])
	_key(KEY_ESCAPE)
	assert(_game.phase == GameController.Phase.RECRUIT)
	assert(ViewAdapter.recruit_state(_game.flow) == before)
	_key(KEY_H)
	await _frames(2)
	assert(not panel.visible)
	_key(KEY_H)
	await _frames(2)
	assert(panel.visible)
	var purchase := _game.flow.human().shop_units[0]
	var card := _game.recruit.node_for("shop", 0)
	var center := card.get_global_rect().get_center()
	_move(center)
	await _frames(15)
	assert(_game.recruit._tips.tip.visible and not panel.visible)
	_mouse(center, true)
	_move(here)
	await _frames(2)
	assert(_game.recruit.is_holding() and not panel.visible)
	_mouse(here, false)
	assert(_game.phase == GameController.Phase.RECRUIT)
	assert(not _game.recruit.is_holding())
	# The bare wood below the shop is a legal buy into hand. The link never owns that drop.
	assert(_game.flow.human().hand[-1].def.id == purchase)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _key(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		get_tree().root.push_input(event, true)


func _move(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_tree().root.push_input(motion, true)


func _mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	get_tree().root.push_input(event, true)


func _click(at: Vector2) -> void:
	_move(at)
	for down: bool in [true, false]:
		_mouse(at, down)
		await get_tree().process_frame
