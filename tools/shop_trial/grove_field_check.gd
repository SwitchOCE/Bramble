extends SceneTree
## Run with --headless --quit-after 2 -s res://tools/shop_trial/grove_field_check.gd.
## Compare real recorded opponents, then replay the last shop and fight of each full game.

const Field := preload("res://tools/shop_trial/field.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Practice := preload("res://tools/shop_trial/practice_flow.gd")
const Formation := preload("res://tools/shop_trial/grove_field_formation.gd")
const Keepsakes := preload("res://tools/shop_trial/grove_keepsakes.gd")

var content := Trial.content_for(Trial.SHIFT)
var effects := {}


func _initialize() -> void:
	assert(_formation())
	assert(_standard())
	assert(_officer())
	var pin := PackedStringArray(["--field", "900"])
	assert(Field.full_seed(101, pin) == 900 and Field.full_seed(104, pin) == 900)
	assert(Field.full_seed(101, PackedStringArray(["--field"])) == -1)
	var guided := Field.lineup(Trial.SHIFT, 700)
	assert(guided == ["board", "pairs", "levels", "board", "pairs", "levels", "board"])
	assert(Field.lineup(Trial.STAMPED, 900) == guided)
	var old := Field.lineup(Trial.SHIFT, 900)
	assert(old == ["board", "pairs", "levels", "relief", "pairs", "levels", "relief"])
	var seen := {}
	var boards := {}
	var seats := {}
	for game_seed: int in [1, 2, 3, 1]:
		var field := Field.new()
		var start := Time.get_ticks_msec()
		var source := Field.full_seed(game_seed, PackedStringArray())
		var buyers := Field.lineup(Trial.SHIFT, source)
		var grove := buyers.find("compost") + 1
		seats[grove] = true
		buyers.sort()
		assert(buyers == ["board", "compost", "levels", "levels", "pairs", "relief", "relief"])
		var error := field.generate(content, Trial.SHIFT, source)
		assert(error.is_empty() and field.runs.size() == 7, error)
		var elapsed := Time.get_ticks_msec() - start
		var ids: Array[String] = []
		for seat: int in range(1, 8):
			ids.append(field.runs[seat].id)
		if seen.has(game_seed):
			assert(seen[game_seed] == ids)
			break
		for previous: Array in seen.values():
			for id: String in ids:
				assert(id not in previous)
		seen[game_seed] = ids
		var team: Array[String] = []
		for item: Variant in field.runs[grove].payload_for_round(8)["board"]:
			if item != null:
				team.append(str(item["def"]))
		var label := ", ".join(team)
		assert(not boards.has(label))
		boards[label] = true
		print("Seed ", game_seed, " in ", elapsed, " ms. Compost seat ", grove, " turn 8: ", label)
		assert(_play(field, game_seed, grove))
	assert(seats.size() > 1)
	assert(effects.has("thorn_seed") and effects.has("thorn_root") and effects.has("thorn_grow"))
	print("PASS: three fields, repeat generation and exact full-game retries. Compost ", effects)
	quit()


func _formation() -> bool:
	var game := content.new_session(1)
	Trial.install(game, Trial.SHIFT)
	var me := game.player(0)
	for slot: int in game.geometry.slot_count:
		var id := &"old-campaigner"
		if slot == 1:
			id = &"hedge-knight"
		if slot == 5:
			id = &"territorial"
		me.place(game.new_unit(game.library.get_card(id), false), slot)
	assert(Formation.arrange(game, me).is_empty())
	assert(Keepsakes.grant(game, me, Keepsakes.HORN))
	me.board[5].worked_this_turn = true
	assert(Formation.arrange(game, me).is_empty())
	me.board[5].worked_this_turn = false
	me.slots[5].renown = 1
	assert(Formation.arrange(game, me).is_empty())
	me.slots[5].renown = 0
	var moves := Formation.arrange(game, me)
	assert(moves == [{"type": "to_hand", "slot": 5}])
	assert(game.act(0, moves[0]).is_empty())
	assert(Formation.arrange(game, me).is_empty())
	assert(game.act(0, {"type": "move", "from": 1, "to": 5}).is_empty())
	me.slots[1].renown = 1
	assert(Formation.arrange(game, me).is_empty())
	me.slots[1].renown = 0
	assert(Formation.arrange(game, me) == [{"type": "move", "from": 5, "to": 1}])
	return true


## Keep the stronger of two reservists on the board. Leave Renown intact.
func _standard() -> bool:
	var game := content.new_session(1)
	Trial.install(game, Trial.SHIFT)
	var me := game.player(0)
	assert(Keepsakes.grant(game, me, Keepsakes.STANDARD))
	var card := game.library.get_card(&"territorial")
	var large := game.new_unit(card, true)
	var small := game.new_unit(card, false)
	me.place(large, 0)
	me.place(small, 1)
	for slot: int in [2, 3, 4]:
		me.place(game.new_unit(game.library.get_card(&"bumblebee"), false), slot)
	var plan := Formation.arrange(game, me)
	assert(plan == [{"type": "to_hand", "slot": 1}])
	assert(game.act(0, plan[0]).is_empty())
	assert(me.board[0] == large and me.hand[0] == small)
	assert(Formation.arrange(game, me).is_empty())
	assert(game.act(0, {"type": "move", "from": 0, "to": 2}).is_empty())
	me.slots[2].renown = 1
	assert(Formation.arrange(game, me).is_empty())
	me.slots[2].renown = 0
	assert(Formation.arrange(game, me) == [{"type": "move", "from": 2, "to": 0}])
	return true


## The advance swaps the Sergeant out of the lead. Move it from its new
## slot so the Private can step in when the Ballista falls.
func _officer() -> bool:
	var game := content.new_session(1)
	Trial.install(game, Trial.SHIFT)
	var me := game.player(0)
	assert(Keepsakes.grant(game, me, Keepsakes.STANDARD))
	var officer := game.new_unit(game.library.get_card(&"recruiting-sergeant"), false)
	var ballista := game.new_unit(game.library.get_card(&"toothpick-ballista"), false)
	me.place(officer, 0)
	me.place(ballista, 2)
	var plan := Formation.arrange(game, me)
	assert(plan.size() == 2)
	for step: Dictionary in plan:
		assert(game.act(0, step).is_empty())
	assert(me.board[0] == ballista and officer.slot in game.geometry.behind(0))
	assert(Formation.arrange(game, me).is_empty())
	return true


func _play(field: Field, game_seed: int, grove: int) -> bool:
	var flow := field.match_game(content, Trial.SHIFT, game_seed)
	var bot := SimpleBot.new(Rng.derive(game_seed, "autoplay"))
	var last_shop := {}
	var last_fight := {}
	var meetings: Array[int] = []
	while not flow.is_over() and flow.human_alive():
		flow.start_round()
		last_shop = flow.session.view_for(0)
		for step: int in Bot.MAX_ACTIONS:
			if flow.human().turn_ended:
				break
			assert(flow.act(bot.choose(flow.session, flow.human())).is_empty())
		assert(flow.human().turn_ended)
		last_fight = flow.finish_round()
		if last_fight.opponent == grove:
			meetings.append(flow.session.round_number)
	flow.play_out()
	assert(flow.is_over() and flow.session.record == null)
	var seen := {}
	for fight: Dictionary in flow.session.fights:
		var seats: Array = fight.players
		if grove not in seats:
			continue
		for event: Dictionary in fight.events:
			if event.type != "trigger" or event.side != seats.find(grove):
				continue
			var id := str(event.mechanic)
			if id.begins_with("thorn_"):
				effects[id] = true
				seen[id] = CoreUtil.to_int(seen.get(id, 0)) + 1
	print(
		"  Meetings ", meetings, ", all Compost fights ", seen, ", place ", flow.human().placement
	)
	assert(not meetings.is_empty())
	return _retry(field, flow, last_shop, last_fight)


func _retry(field: Field, flow: Practice, last_shop: Dictionary, last_fight: Dictionary) -> bool:
	var retry := field.match_game(content, Trial.SHIFT, flow.game_seed)
	var turn := flow.turns.size()
	assert(retry.repeat_before(flow.turns, turn).is_empty())
	retry.start_round()
	assert(retry.session.view_for(0) == last_shop)
	for action: Dictionary in flow.turns[turn - 1]:
		assert(retry.act(action).is_empty())
	assert(retry.finish_round() == last_fight)
	retry.play_out()
	assert(retry.session.placements() == flow.session.placements())
	return true
