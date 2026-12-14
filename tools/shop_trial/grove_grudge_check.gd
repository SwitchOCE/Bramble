extends "res://tools/shop_trial/grove_welcome_check.gd"
## The opening hover, then controlled board changes for Outnumbered and Grudge.


func _run() -> void:
	Sound.table = {}
	await _start()
	assert(_me.shop_units[0] == &"brock-cub")
	var before := ViewAdapter.recruit_state(_game.flow)
	var words := await _inspect("shop", 0)
	assert("Fury 1" in words and "Grudge 1" in words and "Grow" not in words)
	assert("Short by Fury Grudge 0 +1 +0/+1 1 +2 +1/+2 2 +3 +2/+3" in words)
	assert("Your count" not in words and "each time" in words and "next turn" in words)
	await _shot("cub")
	await _alt(true)
	assert("+2/+4" in _read() and "Grudge 2" in _read())
	await _alt(false)
	assert(_read() == words and ViewAdapter.recruit_state(_game.flow) == before)

	await _drag(_center("shop", 0), _center("slot", 0))
	_screen.settle()
	assert(_me.board[0] != null)
	words = await _inspect("board", 0)
	assert("Your count now · 1" in words)
	await _shot("alone")
	# A reserve, an unseen enemy and a Squire in back do not change this count.
	var session := _game.flow.session
	session.player(session.opponent_of(_me.id)).place(_unit(&"hedge-knight"), 0)
	await _redraw()
	assert(await _inspect("board", 0) == words)
	_me.hand.append(_unit(&"territorial"))
	var squire := _unit(&"armsbearer")
	_me.place(squire, 4)
	await _redraw()
	words = await _inspect("board", 0)
	assert("Your count now · 1" in words and "Next in" in words)
	words = await _inspect("board", 4)
	assert("+1/+2" in words and "Fury" not in words and "Squire" in words)
	await _shot("squire")
	_me.remove_from_board(squire)
	_me.place(squire, 1)
	await _redraw()
	assert("Your count now · 2" in await _inspect("board", 0))
	await _keepers()
	_fight()
	print("PASS: shop, golden, count, Squire move, strongest Keeper, Marshal and next turn.")
	get_tree().quit()


func _keepers() -> void:
	# A weaker Keeper appears first. Printed Grudge and a borrowed Grudge
	# must both show the strongest value. The Squire keeps its own value.
	_me.hand.clear()
	_me.hand.append(_unit(&"grudge-keeper"))
	await _redraw()
	var hand := await _inspect("hand", 0)
	assert("1 +2 +1/+2" in hand and "Your count" not in hand)
	_me.place(_me.hand[0], 2)
	_me.hand.clear()
	_me.place(_unit(&"grudge-keeper", true), 3)
	_me.place(_unit(&"hedge-knight"), 5)
	await _redraw()
	var before := ViewAdapter.recruit_state(_game.flow)
	for slot: int in [0, 2, 3, 5]:
		var words := await _inspect("board", slot)
		assert("Grudge 2" in words and "+2/+4" in words and "Grudge 1" not in words)
		assert(_screen.state.board[slot].amounts.badger_grudge == 2)
		if slot == 2:
			assert("at least Grudge 1" in _screen.state.board[slot].text)
			await _shot("giver")
		if slot == 0 or slot == 5:
			var node := _screen.node_for("board", slot)
			var marks := node.find_children("*", "KeywordMark", true, false)
			assert(marks.any(func(mark: KeywordMark) -> bool: return mark.words == "Grudge 2"))
			await _shot("keeper" if slot == 0 else "knight")
	assert("Grudge 1" in await _inspect("board", 1))
	assert(ViewAdapter.recruit_state(_game.flow) == before)
	_me.place(_unit(&"marshal-of-the-red-mist", true), 6)
	await _redraw()
	var boosted := await _inspect("board", 0)
	assert("×3" in boosted and "Your count now · 5" in boosted)
	assert("0 +3 +0/+2 1 +6 +2/+4 2 +9 +4/+6" in boosted)
	await _shot("marshal")


func _fight() -> void:
	# Force a loss one short. Six starters on each side, but our Marshal
	# is in back. The Cub dies and Grudge pays once, at the next turn.
	var session := _game.flow.session
	var rival := session.player(session.opponent_of(_me.id))
	for slot: int in 6:
		rival.place(_unit(&"weasel", true), slot)
	var cub := _me.board[0]
	var attack := cub.stats.own_attack()
	var health := cub.stats.own_health()
	var fights := session.finish_round()
	var saw_fury := false
	for fight: Dictionary in fights:
		var players: Array = fight["players"]
		var side := players.find(_me.id)
		if side < 0:
			continue
		for event: Dictionary in fight["events"]:
			if event.type == "buff" and event.side == side and event.slot == cub.slot:
				assert(event.attack == cub.attack() + 6 and not event.permanent)
				saw_fury = true
				break
	assert(saw_fury)
	assert(_me.last_fight_report.outnumbered_by == 1 and not _me.last_fight_report.survived(cub))
	assert(cub.stats.own_attack() == attack and cub.stats.own_health() == health)
	session.start_round()
	assert(cub.stats.own_attack() == attack + 2 and cub.stats.own_health() == health + 4)


func _unit(id: StringName, golden := false) -> Unit:
	var session := _game.flow.session
	return session.new_unit(session.library.get_card(id), golden)


func _alt(down: bool) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ALT
	key.pressed = down
	get_tree().root.push_input(key, true)
	await _frames(3)


func _redraw() -> void:
	_move(Vector2(380, 665))
	_game.flow.session.recruit.refresh_auras(_me)
	_game._show_recruit("")
	_screen.settle()
	await _frames(4)


func _inspect(zone: String, slot: int) -> String:
	var node := _screen.node_for(zone, slot)
	_move(node.position + Vector2(node.size.x * 0.5, 45) if zone == "hand" else _center(zone, slot))
	await _frames(6)
	assert(_screen._tips.hot == _screen.node_for(zone, slot))
	return _read()


func _read() -> String:
	var details := _screen._tips.details
	assert(details.size() == 1 and details[0].name == "ShiftDetails")
	var glass := details[0]
	assert(glass.scale == Vector2.ONE)
	var words := PackedStringArray()
	var cells: Array[Rect2] = []
	for child: Control in glass.get_children():
		assert(Rect2(Vector2.ZERO, glass.size).encloses(child.get_rect()))
		if child is Label:
			words.append((child as Label).text)
		if child is GlassText:
			var cell := child.get_rect()
			for other: Rect2 in cells:
				assert(not cell.intersects(other), str(cell, " meets ", other))
			cells.append(cell)
			words.append((child as GlassText).words)
	return " ".join(words)
