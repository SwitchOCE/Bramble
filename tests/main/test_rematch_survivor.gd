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
