extends GutTest
## The scout describes a recent board. A survivor belongs to our own reviewed fight.

const Rival := preload("res://src/table/grove_rival.gd")
const Trial := preload("res://src/table/trial_recruit.gd")

var _content: GameContent


func before_all() -> void:
	_content = Trial.content_for(Trial.SHIFT, true)


func _unit(id: String, side: int, uid: int, slot: int, health: int) -> Dictionary:
	return {
		"id": id,
		"side": side,
		"uid": uid,
		"slot": slot,
		"attack": 6,
		"health": health,
		"keywords": []
	}


## Two Pikemen and a Guard. Only the Pikeman in the back row is still standing.
func _loss(side := 1, turn := 4) -> Dictionary:
	var pair := [0, 3] if side == 1 else [3, 0]
	var boards := [[], []]
	var guard := _unit("hedge-knight", side, 5, 0, 22)
	guard.keywords = ["taunt"]
	boards[side] = [
		guard, _unit("needle-pikeman", side, 6, 1, 9), _unit("needle-pikeman", side, 7, 5, 36)
	]
	boards[1 - side] = [_unit("territorial", 1 - side, 1, 0, 4)]
	var left := [[], []]
	left[side] = [7]
	var events := [
		{"type": "combat_start", "players": pair, "boards": boards},
		{"type": "death", "side": side, "uid": 5, "slot": 0},
		{"type": "death", "side": side, "uid": 6, "slot": 1},
		{"type": "damage", "side": side, "uid": 7, "amount": 34, "health": 2, "from_attack": false},
		{"type": "death", "side": 1 - side, "uid": 1, "slot": 0},
		{"type": "combat_end", "winner": side, "survivors": left}
	]
	return {
		"round": turn,
		"players": pair,
		"loser": 0,
		"result": {"winner": side, "survivors": left},
		"events": events
	}


func test_only_the_reviewed_opponent_and_final_life_count() -> void:
	for side: int in 2:
		var fight := _loss(side)
		var saved := fight.duplicate(true)
		assert_eq(
			Rival.lone_survivor(_content, [fight], 3, 4),
			{"turn": 4, "name": "Needle Pikeman", "slot": 5, "health": 2}
		)
		assert_eq(fight, saved)
		for seat: int in [Matchmaking.GHOST, 0, 1]:
			assert_true(Rival.lone_survivor(_content, [fight], seat, 4).is_empty())
		assert_true(Rival.lone_survivor(_content, [fight], 3, 5).is_empty())


func test_returns_summons_and_reserves_use_the_new_uid_and_last_health() -> void:
	var arrivals := {"return": "husk-sentry", "summon": "hopper", "reserve": "territorial"}
	for kind: String in arrivals:
		var fight := _loss(0)
		var events: Array = fight.events
		var id := str(arrivals[kind])
		var entry := _unit(id, 0, 8, 5, 1)
		entry.type = kind
		if kind == "return":
			events[0].boards[0][2].id = id
			entry.from_uid = 7
		if kind == "reserve":
			entry.from_hand = true
		events.insert(4, {"type": "death", "side": 0, "uid": 7, "slot": 5})
		events.insert(5, entry)
		events.insert(6, {"type": "buff", "side": 0, "uid": 8, "health": 5})
		fight.result.survivors[0] = [8]
		var card := _content.library.get_card(StringName(id))
		assert_eq(
			Rival.lone_survivor(_content, [fight], 3, 4),
			{"turn": 4, "name": card.name, "slot": 5, "health": 5}
		)
		# The result and the replay must agree, even with just one card each.
		fight.result.survivors[0] = [7]
		assert_true(Rival.lone_survivor(_content, [fight], 3, 4).is_empty())


func test_a_later_meeting_replaces_the_loss_and_a_retry_excludes_future_turns() -> void:
	var latest := _loss(0, 7)
	var other := _loss(1, 8)
	other.players = [1, 3]
	var fights := [_loss(1, 9), _loss(1, 4), other, latest]
	var boards := [{"turn": 4}, {"turn": 7}, {"turn": 9}]
	var index := Rival.last_meeting(fights, boards, 3, 9)
	assert_eq(index, 1)
	var prior := CoreUtil.to_int(boards[index].turn)
	assert_eq(CoreUtil.to_int(Rival.lone_survivor(_content, fights, 3, prior).turn), 7)
	latest.loser = 3
	assert_true(Rival.lone_survivor(_content, fights, 3, prior).is_empty())
	latest.loser = -2
	latest.result.winner = -1
	assert_true(Rival.lone_survivor(_content, fights, 3, prior).is_empty())
	latest.loser = 0
	latest.result.winner = 0
	latest.result.survivors[0] = [6, 7]
	assert_true(Rival.lone_survivor(_content, fights, 3, prior).is_empty())
	assert_eq(Rival.last_meeting(fights, [{"turn": 4}], 3, 9), -1)


func test_incomplete_or_mismatched_recordings_show_no_survivor() -> void:
	var fight := _loss()
	var events: Array = fight.events
	events[0].players = [3, 0]
	assert_true(Rival.lone_survivor(_content, [fight], 3, 4).is_empty())
	events[0].players = [0, 3]
	events.pop_back()
	assert_true(Rival.lone_survivor(_content, [fight], 3, 4).is_empty())
	events.clear()
	assert_true(Rival.lone_survivor(_content, [fight], 3, 4).is_empty())


func test_a_rematch_keeps_the_guard_and_the_survivor_above_the_review_button() -> void:
	var game := GameController.new()
	autofree(game)
	game.recruit = RecruitScreen.new()
	game.add_child(game.recruit)
	game.recruit._g = game.recruit._geom()
	var practice := Rival.Practice.new()
	practice.content = _content
	practice.session = _content.new_session(3)
	practice.outcomes[4] = "You took 5 damage"
	game.flow = practice
	var panel := Rival.new(game)
	add_child_autofree(panel)
	panel.set_process(false)
	var fights := [_loss()]
	panel._turn = 5
	panel._recent = Rival.Glimpse.last(fights, 5, 3, practice.session.geometry)
	panel._fact = {"id": Rival.ATTACKS, "unit": "hedge-knight", "amount": 4, "uid": 5}
	panel._survivor = Rival.lone_survivor(_content, fights, 3, 4)
	panel._fill(3, 4)
	var words: Array[String] = []
	for child: Control in panel.get_children():
		assert_true(Rect2(Vector2.ZERO, panel.size).encloses(child.get_rect()))
		assert_eq(child.mouse_filter, Control.MOUSE_FILTER_IGNORE)
		if child is GlassText:
			words.append((child as GlassText).words)
	assert_true(panel.has_node("LastCard/GuardShoulders"))
	assert_has(words, "Last turn · 3 starters")
	assert_has(words, "Only Guard up front.")
	assert_has(words, "Turn 4 · You took 5 damage")
	assert_has(words, "hit Hedge Knight.")
	assert_has(words, "Only Needle Pikeman survived.")
	assert_has(words, "Back row · 2 Health left")
	assert_has(words, "Review turn 4")
	assert_lt(panel.get_rect().end.x, game.recruit.slot_xy(0).x)
	assert_gt(panel.position.y, game.recruit.slot_xy(0).y)
	assert_lt(panel.get_rect().end.y, game.recruit.slot_xy(4).y + game.recruit.card_box().y)
	panel._recent.detail = "Took 4 attacks."
	panel._fill(3, 4)
	words.clear()
	for child: Control in panel.get_children():
		if child is GlassText:
			words.append((child as GlassText).words)
	assert_has(words, "Took 4 attacks.")
	assert_does_not_have(words, "hit Hedge Knight.")
	assert_has(words, "Only Needle Pikeman survived.")
	await wait_process_frames(2)


## Same Hedge Knight, different combat UID, side, slot and opponent. The newer
## opening includes Renown, so the change alone cannot establish lasting growth.
func _two_openings() -> GameSession:
	var session := _content.new_session(8)
	var rival := session.player(3)
	var guard := session.new_unit(session.library.get_card(&"hedge-knight"), false)
	guard.stats.set_attack = 12
	guard.stats.set_health = 36
	rival.place(guard, 0)
	session.player(0).place(session.new_unit(session.library.get_card(&"hedgerow-scout"), false), 0)
	session.round_number = 7
	session._fight(0, 3)
	rival.remove_from_board(guard)
	rival.place(guard, 3)
	guard.stats.set_health = 65
	rival.slots[3].renown = 22
	session.round_number = 10
	session._fight(3, 1)
	session.round_number = 11
	session.pairings = [[0, 3]]
	return session


func test_compare_only_the_scouted_starter_with_our_last_meeting() -> void:
	var session := _two_openings()
	var guard := session.player(3).board[3]
	var saved := session.fights.duplicate(true)
	var expected := {
		"seat": 3,
		"prior": 7,
		"latest": 10,
		"id": "hedge-knight",
		"recruit_uid": guard.uid,
		"attack": 12,
		"health": 36,
		"latest_attack": 34,
		"latest_health": 87
	}
	assert_eq(Rival.returning_starter(session), expected)
	assert_eq(session.fights, saved)
	# The upcoming board may already be empty. A later retry's fight isn't evidence either.
	session.player(3).remove_from_board(guard)
	var future := session.fights[0].duplicate(true)
	future.round = 11
	session.fights.append(future)
	assert_eq(Rival.returning_starter(session), expected)
	var first: Dictionary = session.fights[0].events[0].boards[1][0]
	first.attack = 34
	assert_eq(Rival.returning_starter(session), expected.merged({"attack": 34}, true))
	first.health = 87
	assert_true(Rival.returning_starter(session).is_empty())


func test_no_namesakes_arrivals_or_ambiguous_recruits() -> void:
	var session := _two_openings()
	var first: Dictionary = session.fights[0].events[0].boards[1][0]
	var last: Dictionary = session.fights[1].events[0].boards[0][0]
	# Combat UIDs are local. An exact name, slot and combat UID still aren't enough.
	first.uid = last.uid
	first.slot = last.slot
	var changes := {"recruit_uid": 555, "golden": true, "id": "gate-warden", "side": 0, "health": 0}
	for key: String in changes:
		var original: Variant = first[key]
		first[key] = changes[key]
		assert_true(Rival.returning_starter(session).is_empty(), key)
		first[key] = original
	# A reserve could carry a real recruit UID. Only the actual opening view qualifies.
	var reserve := last.merged({"type": "reserve", "from_hand": true})
	assert_true(Rival.returning_starter(session, {"card": reserve}).is_empty())
	var board: Array = session.fights[0].events[0].boards[1]
	board.append(first.merged({"slot": 2, "uid": 5}, true))
	assert_true(Rival.returning_starter(session).is_empty())
	board.pop_back()
	# The review could point to another copy under the same printed name.
	board.append(first.merged({"slot": 2, "uid": 5, "recruit_uid": 555}, true))
	assert_true(Rival.returning_starter(session).is_empty())
	board.pop_back()
	first.recruit_uid = -1
	last.recruit_uid = -1
	assert_true(Rival.returning_starter(session).is_empty())


func test_no_ghost_recording_bye_or_fallback_to_an_older_meeting() -> void:
	var session := _two_openings()
	for seat: int in [Matchmaking.GHOST, 1]:
		session.pairings = [[0, seat]]
		assert_true(Rival.returning_starter(session).is_empty())
	session.pairings = []
	assert_true(Rival.returning_starter(session).is_empty())
	session.pairings = [[3, 0]]
	session.runs[3] = GhostRun.new()
	assert_true(Rival.returning_starter(session).is_empty())
	session.runs.clear()
	var recent := session.fights[1]
	recent.players = [3, Matchmaking.GHOST]
	recent.events[0].players = [3, Matchmaking.GHOST]
	assert_true(Rival.returning_starter(session).is_empty())
	recent.players = [3, 1]
	recent.events[0].players = [3, 1]
	recent.round = 9
	assert_true(Rival.returning_starter(session).is_empty())
	recent.round = 10
	assert_false(Rival.returning_starter(session).is_empty())
	session.fights.append({"round": 8, "players": [3, 0], "events": []})
	assert_true(Rival.returning_starter(session).is_empty())
	session.fights.pop_back()
	recent.players = [3, 0]
	recent.events[0].players = [3, 0]
	assert_true(Rival.returning_starter(session).is_empty())


func test_no_duplicate_missing_or_contradictory_fight_evidence() -> void:
	for index: int in 2:
		var session := _two_openings()
		var fight := session.fights[index]
		var events: Array = fight.events
		session.fights.append(fight.duplicate(true))
		assert_true(Rival.returning_starter(session).is_empty())
		session.fights.pop_back()
		events[0].players = [3, 2]
		assert_true(Rival.returning_starter(session).is_empty())
		events[0].players = fight.players
		events[-1].winner = -1
		assert_true(Rival.returning_starter(session).is_empty())
		events.pop_back()
		assert_true(Rival.returning_starter(session).is_empty())
		events.clear()
		assert_true(Rival.returning_starter(session).is_empty())


func _panel_words(panel: Rival) -> Array[String]:
	var words: Array[String] = []
	for child: Control in panel.get_children():
		assert_true(Rect2(Vector2.ZERO, panel.size).encloses(child.get_rect()))
		if child is GlassText:
			words.append((child as GlassText).words)
	return words


func test_two_openings_share_one_scout_and_yield_to_a_full_history() -> void:
	var game := GameController.new()
	autofree(game)
	game.recruit = RecruitScreen.new()
	game.add_child(game.recruit)
	game.recruit._g = game.recruit._geom()
	var practice := Rival.Practice.new()
	practice.content = _content
	var session := _two_openings()
	practice.session = session
	practice.outcomes[7] = "You took 8 damage"
	game.flow = practice
	var panel := Rival.new(game)
	add_child_autofree(panel)
	panel.set_process(false)
	panel._turn = 11
	panel._recent = Rival.Glimpse.last(session.fights, 11, 3, session.geometry)
	panel._returning = Rival.returning_starter(session, panel._recent)
	assert_eq(panel._returning, Rival.returning_starter(session))
	panel._fill(3, 7)
	var words := _panel_words(panel)
	assert_has(words, "Last turn · 1 starter")
	assert_has(words, "Turn 7 · You took 8 damage")
	assert_has(words, "Hedge Knight started at 12/36.")
	assert_has(words, "Review turn 7")
	var card := panel.get_node("LastCard") as GlassCard
	assert_true(card.attack == 34 and card.health == 87)
	panel._fact = {"id": Rival.ATTACKS, "unit": "hedge-knight", "amount": 4, "uid": 2}
	panel._survivor = {"turn": 7, "slot": 5, "name": "Needle Pikeman", "health": 2}
	panel._fill(3, 7)
	words = _panel_words(panel)
	assert_does_not_have(words, "Hedge Knight started at 12/36.")
	assert_has(words, "hit Hedge Knight.")
	assert_has(words, "Only Needle Pikeman survived.")
	assert_has(words, "Review turn 7")
	await wait_process_frames(2)
