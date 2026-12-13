extends "res://tools/shop_trial/grove_discover_check.gd"
## --procession --understudy also takes both routes in the real turn 7 shop.

const Buyer := preload("res://tools/shop_trial/buyer.gd")
const SEED := 8315
const NOW := "Triple now for a tier 5 reward."
const LATER := "Tier 6 if you level first."
const SIX := "Triple now for a tier 6 reward."


func _run() -> void:
	Sound.table = {}
	_app.set_process(false)
	add_child(_app)
	_app._turn = 1
	_app.content = App.Trial.content_for(SHIFT)
	_app._active_field = App.Field.new()
	assert(_app._active_field.generate(_app.content, SHIFT, 67520).is_empty())
	var args := OS.get_cmdline_user_args()
	if "--understudy" in args and "--procession" in args and "--trail" not in args:
		await _compare()
	_edges()
	print("PASS Reward timing: ordinary pair, legal buy, short gold, full hand and tier cap")
	get_tree().quit()


func _opening() -> App.Practice:
	var flow := _app._active_field.match_game(_app.content, SHIFT, SEED)
	for turn: int in range(1, 6):
		flow.start_round()
		if turn == 5:
			assert(flow.act({"type": "keepsake", "id": str(flow.auto_keepsake())}).is_empty())
		var bot := Buyer.new()
		bot.take_turn(flow.session, flow.human(), Buyer.LEVELS)
		for step: Dictionary in bot.acts:
			assert(step.result == "")
			flow.turns[-1].append(step.action)
		flow.finish_round()
	flow.start_round()
	assert(flow.act({"type": "upgrade"}).is_empty())
	assert(flow.act({"type": "end_turn"}).is_empty())
	flow.finish_round()
	_begin(flow)
	return flow


func _read() -> String:
	var words := _game.recruit._tips.last_box()
	var lines: PackedStringArray = []
	for child: Node in words.get_children():
		var line := child as GlassText
		if line != null:
			assert(words.get_global_rect().encloses(line.get_global_rect()))
			if line.words in [NOW, LATER, SIX]:
				assert(line.font_px >= KeywordStyle.BODY_PX and line.weight >= 700)
				assert(line.colour == KeywordStyle.WORD)
			lines.append(line.words)
	return " ".join(lines)


func _compare() -> void:
	var flow := _opening()
	var table := _game.recruit
	var me := flow.human()
	assert(
		me.gold == 22 and table.state.upgrade_cost == 19 and me.shop_units[3] == &"hedgerow-scout"
	)
	var initial := RecordState.state_hash(flow.session)
	await _frames(7)
	await _dwell(table.node_for("shop", 3))
	var text := _read()
	assert(text.count(NOW) == 1 and text.count(LATER) == 1 and text.count("COSTS 2") == 1)
	assert(_terms().has("hand-me-down"))
	await _snap("third-scout")
	await _alt(true)
	assert(table._tips._previewing and NOW not in _read() and LATER not in _read())
	await _snap("scout-golden")
	await _alt(false)
	assert(_read() == text)
	_key(KEY_TAB)
	await _frames(3)
	assert(_read() == text and RecordState.state_hash(flow.session) == initial)
	assert(flow.turns[6].is_empty())
	_buy_scout()
	_game.request({"type": "upgrade"})
	_check_reward(flow, 5)
	var later := _app._active_field.match_game(_app.content, SHIFT, SEED)
	assert(later.repeat_before(flow.turns, 7).is_empty())
	_begin(later)
	assert(RecordState.state_hash(later.session) == initial)
	_game.request({"type": "upgrade"})
	_game.recruit.settle()
	await _dwell(_game.recruit.node_for("shop", 3))
	text = _read()
	assert(NOW not in text and LATER not in text and SIX in text)
	await _snap("level-first")
	_buy_scout()
	_check_reward(later, 6)
	print("PASS 8315/67520: buy first, tier 5. Level first, tier 6. Both cast at tier 5.")


func _buy_scout() -> void:
	_game.request({"type": "buy", "index": 3, "target": -1})
	_game.recruit.settle()


func _check_reward(flow: App.Practice, tier: int) -> void:
	var me := flow.human()
	assert(me.tier == 5 and me.gold == 1)
	assert(me.hand[0].golden and me.hand[0].def.id == &"hedgerow-scout")
	assert(me.hand[1].counter(&"trial_tier") == tier)
	_game.request({"type": "play", "hand": 1})
	assert(me.discover_options.size() == 3)
	for id: StringName in me.discover_options:
		assert(flow.session.library.get_card(id).tier == tier)


func _notes(flow: App.Practice) -> Array:
	var state := ViewAdapter.recruit_state(flow)
	Game.Clarity.prepare(state, flow)
	return state.shop_units[3].reminders


func _edges() -> void:
	var flow := _app._active_field.match_game(_app.content, SHIFT, SEED)
	flow.start_round()
	var game := flow.session
	var me := flow.human()
	var scout := game.library.get_card(&"hedgerow-scout")
	me.shop_units[3] = scout.id
	me.place(game.new_unit(scout, false), 0)
	me.hand.append(game.new_unit(scout, true))
	me.tier = 4
	me.gold = 50
	assert(_notes(flow).is_empty())
	me.hand[0] = game.new_unit(scout, false)
	me.gold = 0
	assert(_notes(flow).is_empty())
	me.gold = game.rules.upgrade_cost(me) + game.rules.unit_price(me, scout) - 1
	assert(_notes(flow) == [NOW])
	me.gold += 1
	assert(_notes(flow) == [NOW, LATER])
	for tier: int in [5, 6]:
		me.gold = 50
		me.tier = tier
		assert(_notes(flow) == [SIX])
	# A full hand can still buy straight to a vacant board slot.
	var spell := game.library.get_card(UnitLibrary.TRIPLE_REWARD_ID)
	while me.hand.size() < game.rules.hand_limit(me):
		me.hand.append(game.new_unit(spell, false))
	assert(_notes(flow).size() == 1)
	for slot: int in me.empty_slots():
		me.place(game.new_unit(scout, true), slot)
	assert(_notes(flow).is_empty())
