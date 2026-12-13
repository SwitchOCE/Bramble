extends "res://tools/shop_trial/grove_glimpse_check.gd"
## Two ordinary late shops, plus a constructed pair for the triple reward.

const SHIFT := App.Trial.SHIFT


func _run() -> void:
	Sound.table = {}
	_app.set_process(false)
	add_child(_app)
	_app._turn = 1
	_app.content = App.Trial.content_for(SHIFT)
	await _seek()
	await _forage()
	await _triple_pick()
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
		var alt := InputEventKey.new()
		alt.keycode = KEY_ALT
		alt.pressed = down
		get_tree().root.push_input(alt, true)
		await _frames(2)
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
	await _click(table.node_for("discover", 2).get_global_rect().get_center())
	assert(flow.human().hand.back().def.id == &"lone-hawthorn")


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
