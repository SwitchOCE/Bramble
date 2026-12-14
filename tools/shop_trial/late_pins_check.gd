extends "res://tools/shop_trial/market_cast_check.gd"
## Two real casts on each side. The Log and a bell share a slot, beside
## a posted Adder. The last bell in each row hangs over an empty seat.

const Late := preload("res://src/table/late_spells.gd")
const Results := preload("res://src/table/grove_result.gd")


func _run() -> void:
	GameSettings.set_muted(true, false)
	_flow.content = Trial.content_for(Trial.SHIFT, true)
	_flow.game_seed = 100
	_flow.session = _flow.content.new_session(_flow.game_seed)
	Trial.install(_flow.session, Trial.SHIFT, true)
	_start(_flow)
	var session := _flow.session
	_prepare(_flow.human(), session.geometry.back)
	_prepare(session.player(session.opponent_of(0)), session.geometry.front)
	_game.request({"type": "end_turn"})
	_game.fight.set_process(false)
	await _opening(_game.fight, "fight")
	_game.fight.skip()
	_check(_game.fight, true)
	_game._after_fight()
	# The next shop has already cleared the marks on both live players.
	_game._open_past_boards()
	await _opening(_game._past_screen, "history")
	_game._watch_past(_game._recording(1))
	_game._rewatch._pause()
	await _opening(_game._rewatch.fight, "rewatch")
	_game._back_to_shop()
	_game.request({"type": "end_turn"})
	_check(_game.fight, false)
	_game.fight.skip()
	var result := Results.new()
	result.boards = _game._past_boards
	result.review_content = _flow.content
	result.outcomes = _flow.outcomes
	result.remember(_flow)
	await close_match(_game)
	add_child(result)
	result.show_board(0)
	await _opening(result._review, "boards")
	result.show_board(1)
	_check(result._review, false)
	result.show_board(0)
	_check(result._review, true)
	result.close_review()
	# Earlier practice still uses the same table, even given a marked view.
	var earlier := FightScreen.new()
	add_child(earlier)
	Game.Rewatch.fit(earlier, Trial.content_for(Trial.SHIFT))
	earlier.show_state(result.boards[0])
	_check(earlier, false)
	earlier.queue_free()
	result.queue_free()
	Sound._queued.clear()
	for voice: AudioStreamPlayer in Sound._players:
		voice.stop()
	await _frames(5)
	print("PASS both spell pins, fight, history, rewatch, See boards, expiry and old practice.")
	get_tree().quit()


func _prepare(player: PlayerState, row: Array[int]) -> void:
	var session := _flow.session
	player.gold = 12
	player.tier = 4
	var ids: Array[StringName] = [
		&"hedge-knight",
		&"husk-sentry",
		&"hedgerow-scout",
		&"territorial",
		&"flying-ace",
		&"gate-warden",
		&"sweetbriar"
	]
	ids[row[0]] = &"old-stump"
	ids[row[1]] = &"heath-adder"
	for i: int in ids.size():
		if i != row[-1]:
			player.place(session.new_unit(session.library.get_card(ids[i]), false), i)
	var ctx := RecruitContext.new(session, session.recruit, player)
	ctx.slot_keyword(row[1], Game.GuardPosts.GuardPost.ID, null)
	ctx.slot_keyword(row[1], &"taunt", null)
	for spell: StringName in [Late.NURSE_LOG, Late.DAWN_CHORUS]:
		player.shop_spells[0] = spell
		var target := row[0] if spell == Late.NURSE_LOG else player.board[row[0]].uid
		assert(session.act(player.id, {"type": "buy", "spell": true, "index": 0}) == "")
		assert(session.act(player.id, {"type": "play", "hand": 0, "target": target}) == "")


func _opening(screen: FightScreen, shot: String) -> void:
	await _frames(3)
	_check(screen, true)
	for side: int in 2:
		var start := GlassScreen.FRONT_SLOTS if side == screen.state.you_side else 0
		var adder := screen.node_for("board", side * GlassScreen.BOARD_SLOTS + start + 1)
		var medal := adder.get_node("VenomGlass") as TextureRect
		assert(medal.is_visible_in_tree())
		var post := screen._slots.get_node("Slot_%d_%d/GuardGlass" % [side, start + 1]) as Control
		assert(post.is_visible_in_tree())
		for key: String in ["NurseLog", "DawnChorus"]:
			var pin := screen._slots.get_node("Slot_%d_%d/%s" % [side, start, key]) as TextureRect
			assert(not pin.get_global_rect().intersects(medal.get_global_rect()))
	await _capture(shot)


func _check(screen: FightScreen, marked: bool) -> void:
	for side: int in 2:
		var geometry := _flow.session.geometry
		var row := geometry.back if side == screen.state.you_side else geometry.front
		for i: int in GlassScreen.BOARD_SLOTS:
			var slot := screen._slots.get_node("Slot_%d_%d" % [side, i]) as Control
			assert(slot.position == screen.unit_xy(side, i))
			for key: String in ["NurseLog", "DawnChorus"]:
				var pin := slot.get_node_or_null(key) as TextureRect
				var wanted := marked and (i == row[0] if key == "NurseLog" else i in row)
				assert((pin != null and pin.is_visible_in_tree()) == wanted)
				if wanted:
					assert(pin.texture != null and pin.mouse_filter == Control.MOUSE_FILTER_IGNORE)
