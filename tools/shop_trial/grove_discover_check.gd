extends "res://tools/shop_trial/grove_glimpse_check.gd"
## Two ordinary late shops, plus a constructed pair for the triple reward.

const SHIFT := App.Trial.SHIFT
const Focus := preload("res://src/table/grove_discover_focus.gd")


func _run() -> void:
	Sound.table = {}
	_app.set_process(false)
	add_child(_app)
	_app._turn = 1
	_app.content = App.Trial.content_for(SHIFT)
	await _seek()
	await _forage()
	await _triple_pick()
	await _thresholds()
	await _long_pair()
	print("PASS Discover: board, hand, Alt, redraw, click, chain, late pick and triple reward")
	get_tree().quit()


func _shop(value: int, turn: int, steps: int) -> App.Practice:
	var field := App.Field.new()
	_app._active_field = field
	assert(field.generate(_app.content, SHIFT, App.Field.full_seed(value, [])) == "")
	var flow := field.match_game(_app.content, SHIFT, value)
	for previous: int in range(1, turn):
		flow.start_round()
		_advance(flow, Bot.MAX_ACTIONS)
		assert(flow.human().turn_ended and flow.session.round_number == previous)
		flow.finish_round()
	_begin(flow)
	_advance(flow, steps)
	_game._show_recruit("")
	_game.recruit.settle()
	return flow


func _begin(flow: App.Practice) -> void:
	_move(Vector2.ZERO)
	_app._begin(flow, false)
	_game = _app.screen as Game
	_game.recruit.settle()


func _advance(flow: App.Practice, steps: int) -> void:
	var bot := SimpleBot.new(Rng.derive(flow.game_seed, "autoplay"))
	for i: int in steps:
		if flow.human().turn_ended:
			break
		assert(flow.act(bot.choose(flow.session, flow.human())).is_empty())


func _prices() -> Array[int]:
	var prices: Array[int] = []
	for offer: Dictionary in _game.recruit.targets_of("discover"):
		var card: Dictionary = offer.card
		prices.append(CoreUtil.to_int(card.get("sell_value", -1)))
	return prices


func _focus() -> Focus:
	return _game.recruit._front.get_node("DiscoverVeil/DiscoverFocus") as Focus


func _alt(down: bool) -> void:
	var alt := InputEventKey.new()
	alt.keycode = KEY_ALT
	alt.pressed = down
	get_tree().root.push_input(alt, true)
	await _frames(3)


func _terms() -> Dictionary:
	var details := _game.recruit._tips.details
	assert(details.size() == 1 and details[0].name == "ShiftDetails" and details[0].visible)
	var terms := {}
	for node: Node in details[0].get_children():
		var mark := node as KeywordMark
		if mark:
			terms[CardTerms.key_of(str(mark.term.get("name", mark.words)))] = mark.term
	return terms


func _pair(slot: int, other: int) -> void:
	var table := _game.recruit
	var focus := _focus()
	var tip := table._tips.tip
	var portrait := tip.get_node("Card") as Control
	assert(focus.get_child_count() == 2 and portrait.is_visible_in_tree())
	assert(RecruitTips.window_rect().encloses(portrait.get_global_rect()))
	var band := focus.get_node("Focus_%d" % slot) as Control
	var title := band.get_child(0) as Label
	assert(title.text == table.state.board[slot].name)
	assert(band.get_global_rect().encloses(title.get_global_rect()))
	var twin := focus.get_node("Twin") as Line2D
	assert(twin.position == table.slot_xy(other))
	var words := tip.get_node("Words") as GlassBox
	for unit: Dictionary in table.targets_of("board"):
		var card: Control = unit.node
		assert(not words.get_global_rect().intersects(card.get_global_rect()))


func _marshals() -> void:
	var table := _game.recruit
	_pair(1, 3)
	var left := _terms()
	assert(left.has("root") and left.has("renown"))
	await _dwell(table.node_for("board", 3))
	_pair(3, 1)
	var right := _terms()
	assert(not right.has("root") and not right.has("renown"))
	await _snap("seek-twin")
	_key(KEY_H)
	await _frames(3)
	assert(_focus().get_child_count() == 0 and table._tips.tip.get_node("Card").get("visible"))
	_key(KEY_H)
	await _frames(3)
	_pair(3, 1)
	await _alt(true)
	assert(_focus().get_child_count() == 0 and table._tips.tip.get_node("Card").get("visible"))
	await _alt(false)
	_pair(3, 1)
	await _dwell(table.node_for("board", 2))
	assert(_focus().get_child_count() == 0 and table._tips.tip.get_node("Card").get("visible"))
	await _dwell(table.node_for("board", 1))
	_pair(1, 3)


func _seek() -> void:
	var flow := _shop(114, 13, 3)
	var table := _game.recruit
	var before := RecordState.state_hash(flow.session)
	assert(flow.human().gold == 27 and _prices() == [2, 1, 2])
	assert(table.targets_of("shop").is_empty() and table.targets_of("spell").is_empty())
	await _frames(8)
	for zone: String in ["board", "hand"]:
		var node := table.node_for(zone, 1 if zone == "board" else 0)
		await _dwell(node)
		assert(table._tips.hot == node and table._tips.tip.visible)
		await _snap("seek-" + zone)
		if zone == "board":
			await _marshals()
		else:
			assert(
				_focus().get_child_count() == 0 and table._tips.tip.get_node("Card").get("visible")
			)
		var at := node.get_global_rect().get_center()
		_mouse(at, true)
		_move(Vector2(440, 140))
		_mouse(Vector2(440, 140), false)
		assert(not table.is_holding())
	_key(KEY_TAB)
	await _frames(2)
	assert(_prices() == [2, 1, 2] and table.targets_of("shop").is_empty())
	var face := table.node_for("discover", 2) as GlassCard
	var words := face.get_global_rect().get_center() + Vector2(220, 0)
	_move(words)
	await _frames(3)
	assert(table._tips.hot == face)
	for down: bool in [true, false]:
		await _alt(down)
		assert(face.golden == down)
	_mouse(words, true)
	var other := table.node_for("discover", 0).get_global_rect().get_center()
	_move(other)
	_mouse(other, false)
	var actions: Array = flow.turns.back()
	assert(actions.size() == 3 and RecordState.state_hash(flow.session) == before)
	await _click(words)
	assert(actions.size() == 4 and flow.human().hand.back().def.id == &"skin-shedder")
	assert(not table.is_discovering() and not table.targets_of("shop").is_empty())
	assert(table.state.hand[-1].sell_value == 2)
	var replay := _app._active_field.match_game(_app.content, SHIFT, 114)
	assert(replay.repeat_before(flow.turns, 13).is_empty())
	replay.start_round()
	for action: Dictionary in actions:
		assert(replay.act(action).is_empty())
	assert(RecordState.state_hash(flow.session) == RecordState.state_hash(replay.session))


func _forage() -> void:
	var flow := _shop(112, 12, 7)
	var table := _game.recruit
	var first := table.node_for("discover", 2)
	assert(table.state.discover.waiting == 1)
	await _click(first.get_global_rect().get_center())
	table.settle()
	assert(_prices() == [1, 3, 1] and table.state.discover.waiting == 0)
	assert(flow.human().hand[0].def.id == &"greatsword-bearer")
	_move(Vector2.ZERO)
	await _frames(4)
	await _snap("forage-second")
	_advance(flow, 30)
	_game._show_recruit("")
	table.settle()
	await _frames(4)
	assert(flow.human().gold == 0 and _prices() == [2, 2, 3])
	assert(flow.human().hand[0].def.id == &"mother-of-thousands")
	await _snap("forage-last")
	await _holly(flow)
	await _click(table.node_for("discover", 2).get_global_rect().get_center())
	assert(flow.human().hand.back().def.id == &"lone-hawthorn")


func _holly(flow: App.Practice) -> void:
	var table := _game.recruit
	var before := RecordState.state_hash(flow.session)
	var actions: Array = flow.turns.back()
	await _dwell(table.node_for("discover", 0))
	await _snap("holly")
	assert(_focus().get_child_count() == 2)
	for slot: int in [0, 3]:
		var band := _focus().get_node("Focus_%d" % slot)
		assert((band.get_child(0) as Label).text == "+6 Thorns")
	var terms := _terms()
	assert(terms.compost.words == "18 in Compost" and "6 extra damage" in terms.thorns.reminder)
	_key(KEY_H)
	await _frames(3)
	assert(_focus().get_child_count() == 0 and _terms() == terms)
	_key(KEY_H)
	await _frames(3)
	assert(_focus().get_child_count() == 2)
	await _alt(true)
	assert(_focus().get_child_count() == 0 and _terms().thorns.reminder == _general())
	await _alt(false)
	assert(_focus().get_child_count() == 2 and _terms() == terms)
	for other: int in [1, 2]:
		await _dwell(table.node_for("discover", other))
		assert(_focus().get_child_count() == 0)
	await _dwell(table.node_for("discover", 0))
	_key(KEY_TAB)
	await _frames(3)
	assert(_focus().get_child_count() == 2 and _terms() == terms)
	assert(RecordState.state_hash(flow.session) == before and actions.size() == 38)
	_check_fielding(flow)


func _general() -> String:
	return _game.recruit._display_table()[Focus.THORNS].reminder_general


func _thorns(unit: Unit) -> int:
	return Focus.Compost.total(unit.hooks(), Focus.THORNS, &"amount")


## Replay and take the other fork. The two Middens get the previewed bonus
## only after fielding Holly, and lose it if they leave the front.
func _check_fielding(flow: App.Practice) -> void:
	var replay := _app._active_field.match_game(_app.content, SHIFT, 112)
	assert(replay.repeat_before(flow.turns, 12).is_empty())
	replay.start_round()
	for action: Dictionary in flow.turns.back():
		assert(replay.act(action).is_empty())
	assert(RecordState.state_hash(flow.session) == RecordState.state_hash(replay.session))
	assert(replay.act({"type": "pick", "index": 0}).is_empty())
	var me := replay.human()
	assert(me.hand[1].def.id == &"holly-knight")
	for unit: Unit in me.board_units():
		assert(_thorns(unit) == 0)
	assert(replay.act({"type": "play", "hand": 1, "slot": 5, "swap": true}).is_empty())
	for unit: Unit in me.board_units():
		assert(_thorns(unit) == (6 if unit.slot in [0, 3] else 0))
	assert(replay.act({"type": "move", "from": 5, "to": 0}).is_empty())
	assert(me.board[0].def.id == &"holly-knight" and _thorns(me.board[0]) == 6)
	assert(me.board[5].def.id == &"mother-midden" and _thorns(me.board[5]) == 0)
	print("PASS Discover focus: 18 in Compost, +6 to two front Briars, fielding and swap")


func _triple_pick() -> void:
	var flow := _app._active_field.match_game(_app.content, SHIFT, 112)
	_begin(flow)
	var me := flow.human()
	var scout := flow.session.library.get_card(&"hedgerow-scout")
	me.place(flow.session.new_unit(scout, false), 0)
	me.hand.append(flow.session.new_unit(scout, false))
	me.discover_options.assign([scout.id, &"territorial", &"home-guard"])
	_game._show_recruit("")
	var table := _game.recruit
	table.settle()
	var card: Dictionary = table.targets_of("discover")[0].card
	assert("Triple" in card.kind_line and not card.has("sell_value"))
	await _click(table.node_for("discover", 0).get_global_rect().get_center())
	assert(me.hand[0].golden and me.hand[1].def.id == &"triple_reward")
	_game.request({"type": "play", "hand": 1})
	table.settle()
	_move(Vector2.ZERO)
	await _frames(5)
	assert(table.is_discovering() and _prices().size() == 3)
	await _snap("triple-reward")
	var id := me.discover_options[1]
	await _click(table.node_for("discover", 1).get_global_rect().get_center())
	assert(me.hand.back().def.id == id and not table.is_discovering())
	# The golden and one fresh Scout don't make another triple. A queued
	# gain can't be sold directly. A short offer uses the original picker.
	me.hand.append(flow.session.new_unit(scout, false))
	me.discover_options.assign([scout.id, &"territorial", &"home-guard"])
	_game._show_recruit("")
	assert(_prices()[0] == 1)
	me.waiting_pile.append(flow.session.new_unit(scout, false))
	_game._show_recruit("")
	assert(_prices() == [-1, -1, -1])
	me.discover_options.resize(2)
	_game._show_recruit("")
	assert(table.targets_of("discover").size() == 2)
	var veil := table._front.get_node("DiscoverVeil") as ColorRect
	assert(veil.size == table._stage.size)


func _inspect_first() -> void:
	_game._show_recruit("")
	var table := _game.recruit
	table.settle()
	await _dwell(table.node_for("discover", 0))


func _thresholds() -> void:
	var flow := _app._active_field.match_game(_app.content, SHIFT, 112)
	_begin(flow)
	var me := flow.human()
	var session := flow.session
	var thorns := session.library.get_card(&"lone-hawthorn")
	var knight := session.library.get_card(&"holly-knight")
	var effect := session.registry.bind(knight.mechanics[0], false, false)
	me.place(session.new_unit(thorns, false), 1)
	me.place(session.new_unit(thorns, false), 4)
	me.discover_options.assign([knight.id, &"territorial", &"home-guard"])
	await _inspect_first()
	assert(_focus().get_child_count() == 0 and _terms().thorns.reminder == _general())
	for i: int in 7:
		var preview := Focus.holly(session, me, knight, effect)
		assert(preview.compost == i and preview.gain == [0, 0, 0, 1, 1, 1, 2][i])
		assert(preview.slots == ([1] if i >= 3 else []))
		me.heap(Focus.Compost.HEAP).add(thorns.id, thorns.tier)
	assert(_thorns(me.board[1]) == 8)
	await _inspect_first()
	assert(_focus().get_child_count() == 1 and _focus().has_node("Focus_1"))
	assert("2 extra damage" in _terms().thorns.reminder)
	me.waiting_pile.append(session.new_unit(knight, false))
	await _inspect_first()
	assert(_focus().get_child_count() == 0 and _terms().thorns.reminder == _general())
	me.waiting_pile.clear()
	me.place(session.new_unit(knight, false), 5)
	session.recruit.refresh_auras(me)
	assert(_thorns(me.board[1]) == 10 and _thorns(me.board[4]) == 8)
	me.hand.append(session.new_unit(knight, false))
	await _inspect_first()
	assert(_focus().get_child_count() == 0 and _terms().thorns.reminder == _general())
	print("PASS 0-6 Compost, 8 + 2 became 10, no waiting or triple forecast")


func _long_pair() -> void:
	var flow := _app._active_field.match_game(_app.content, SHIFT, 112)
	_begin(flow)
	var me := flow.human()
	var unit := flow.session.library.get_card(&"regimental-sergeant-major")
	me.place(flow.session.new_unit(unit, false), 0)
	me.place(flow.session.new_unit(unit, false), 6)
	me.discover_options.assign([&"needle-pikeman", &"old-brock", &"parish-standard-bearer"])
	await _inspect_first()
	await _alt(true)
	var table := _game.recruit
	var words := table._tips.tip.get_node("Words") as GlassBox
	assert(words.size.y * words.scale.y <= 266.01)
	await _alt(false)
	await _dwell(table.node_for("board", 6))
	_pair(6, 0)
	await _snap("long-pair")
