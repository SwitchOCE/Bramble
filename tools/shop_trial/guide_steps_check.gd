extends SceneTree
## Exercise the guide through accepted moves in the same openings the menu uses.

const Field := preload("res://tools/shop_trial/field.gd")
const Opening := preload("res://tools/shop_trial/opening.gd")
const Practice := preload("res://tools/shop_trial/practice_flow.gd")
const Steps := preload("res://tools/shop_trial/guide_steps.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")


func _initialize() -> void:
	var content := GameContent.load_default()
	assert(Steps.current(GameFlow.new(), 5, false, true).is_empty())
	for mode: String in [Trial.CONTROL, Trial.VISITORS, Trial.STAMPED]:
		var field := Field.new()
		assert(field.generate(content, mode, 700) == "")
		for turn: int in [2, 4]:
			var seed_value: int = Opening.SEEDS[turn]
			var flow := field.match_game(content, mode, seed_value)
			assert(Opening.prepare(flow, turn) == "")
			flow.start_round()
			assert(_shop(flow, turn, mode))
			if turn == 2:
				var replay := field.match_game(content, mode, seed_value)
				assert(replay.repeat_before(flow.turns, turn) == "")
				replay.start_round()
				assert(_triple(replay, mode, &"hedgerow-scout"))
		if mode == Trial.STAMPED:
			for seed_value: int in [Opening.SEEDS[5], Opening.REMATCH_SEED]:
				var flow := field.match_game(content, mode, seed_value)
				assert(Opening.prepare(flow, 5) == "")
				flow.start_round()
				assert(_formation(flow, field))
	print("PASS: guide follows both turn 5 boards, hints, replay and six earlier shops.")
	quit()


func _formation(flow: Practice, field: Field) -> bool:
	var rematch := flow.game_seed == Opening.REMATCH_SEED
	var slot := 4 if rematch else 1
	var move := {"type": "move", "from": slot, "to": slot + 1}
	var first := _step(flow)
	assert("15 gold" in first["action"])
	assert(Steps.current(flow, 1, rematch, true).is_empty())
	assert(flow.act({"type": "upgrade"}) == "")
	var next := _step(flow)
	assert(("Harvest Piper" if rematch else "Hedgerow Scout") in next["action"])
	assert(flow.act(move) == "")
	var finish := _step(flow)
	assert("spark" in finish["action"])
	assert(flow.act({"type": "move", "from": slot + 1, "to": slot}) == "")
	assert(_step(flow) == next)
	assert(flow.act({"type": "sell", "slot": slot}) == "")
	assert("Replay" in _step(flow)["action"])
	var replay := field.match_game(flow.content, Trial.STAMPED, flow.game_seed)
	assert(replay.repeat_before(flow.turns, 5) == "")
	replay.start_round()
	assert(_step(replay) == first)
	assert(replay.act(move) == "")
	assert("15 gold" in _step(replay)["action"])
	assert(replay.act({"type": "upgrade"}) == "")
	assert(_step(replay) == finish)
	replay.finish_round()
	replay.start_round()
	assert(Steps.current(replay, 5, rematch, true).is_empty())
	return true


func _shop(flow: Practice, turn: int, mode: String) -> bool:
	var me := flow.human()
	var first := _step(flow)
	var titles := {
		Trial.CONTROL: "Original shop",
		Trial.VISITORS: "Two visitors",
		Trial.STAMPED: "Fixed rewards"
	}
	assert(first["title"] == titles[mode])
	assert(me.gold == (8 if turn == 2 else 11))
	assert(flow.session.rules.upgrade_cost(me) == (7 if turn == 2 else 9))
	if turn == 2:
		assert(&"hedgerow-scout" in me.shop_units)
	else:
		assert(&"territorial" in me.shop_units and &"blackthorn-sapling" in me.shop_units)
	assert(flow.act({"type": "upgrade"}) == "")
	assert(("%d gold left" % me.gold) in _step(flow)["action"])
	assert(flow.act({"type": "freeze"}) == "")
	assert("frozen" in _step(flow)["action"])
	if turn == 4:
		return _triple(flow, mode, &"territorial")
	assert(flow.act({"type": "refresh"}) == "")
	assert("swords" in _step(flow)["action"])
	return true


func _triple(flow: Practice, mode: String, id: StringName) -> bool:
	var me := flow.human()
	assert(flow.act({"type": "buy", "index": me.shop_units.find(id)}) == "")
	var made := _step(flow)
	assert("golden unit" in made["action"])
	assert(("was set" if mode == Trial.STAMPED else "before casting") in made["watch"])
	assert(flow.act({"type": "play", "hand": 0, "slot": me.empty_slots()[0]}) == "")
	assert("Cast" in _step(flow)["action"])
	assert(flow.act({"type": "play", "hand": 0}) == "")
	assert(Steps.current(flow, flow.session.round_number, false, true).is_empty())
	return true


func _step(flow: Practice) -> Dictionary:
	var rematch := flow.game_seed == Opening.REMATCH_SEED
	var turn := flow.session.round_number
	var step := Steps.current(flow, turn, rematch, true)
	var off := Steps.current(flow, turn, rematch, false)
	assert("spark" not in str(off) and "thread" not in str(off))
	for key: String in ["action", "watch"]:
		assert(len(step[key]) <= 89 and len(off[key]) <= 89)
	return step
