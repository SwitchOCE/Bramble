extends SceneTree
## Re-run the two recorded seats with the same live opponents. Compare each
## action's result and each complete fight payload with the loaded ghost.

const Field := preload("res://tools/shop_trial/field.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Buyer := preload("res://tools/shop_trial/buyer.gd")
const Relief := preload("res://tools/shop_trial/shift_buyer.gd")
const Spell := preload("res://tools/shop_trial/shift_spells.gd")

var _content := Trial.content_for(Trial.SHIFT)
var _field := Field.new()


func _initialize() -> void:
	var error := _field.generate(_content, Trial.SHIFT, Field.FULL_SHIFT_SEED)
	assert(error.is_empty() and _field.runs.size() == 7, error)
	for seat: int in _field.runs:
		var run := _field.runs[seat]
		if seat in [4, 7]:
			assert(_verify(seat, run))
		else:
			for turn: int in range(1, run.last_turn + 1):
				assert(_loans(run.payload_for_round(turn)).is_empty())
	assert(_full_game())
	print("PASS: two distinct Reserve buyers, five controls, full game and retry")
	quit()


func _loans(payload: Dictionary) -> Dictionary:
	var loans := {}
	for card: Dictionary in payload["hand"]:
		for grant: Array in card.get("grants", []):
			if grant[0] == Spell.LOAN:
				loans[CoreUtil.to_int(card["uid"])] = card["def"]
	return loans


func _verify(seat: int, run: GhostRun) -> bool:
	var game := _content.new_session(Field.FULL_SHIFT_SEED + seat)
	Trial.install(game, Trial.SHIFT)
	var buyer := Relief.new()
	var sparring := Buyer.new()
	var casts := {}
	var posts := {}
	var tribes := {}
	var calls := 0
	var actions := 0
	for turn: int in range(1, run.last_turn + 1):
		game.start_round()
		var me := game.player(0)
		var first := game.events.size()
		buyer.take_turn(game, me, Relief.LINE)
		for act: Dictionary in buyer.acts:
			assert(act["result"] == "")
			actions += 1
		var payload := run.payload_for_round(turn)
		assert(RecordState.value(payload) == RecordState.fight_players(game)[0])
		var loans := _loans(payload)
		for event: Dictionary in game.events.slice(first):
			if event["type"] == "cast" and event["id"] == Spell.ID:
				assert(loans.has(event["target_uid"]))
				casts[turn] = loans[event["target_uid"]]
			if event["type"] == "ability" and event["mechanic"] == "pigeon_grenadier":
				posts[turn] = event["target"]
				assert(Relief.Post.post_of(me.slots) == event["target"])
		var names := {}
		for unit: Unit in me.board_units():
			names[unit.def.id] = true
			for tribe: String in unit.def.tribes:
				tribes[tribe] = true
		if me.board_count() == 7:
			assert(names.size() >= 4)
		for other: PlayerState in game.alive_players():
			if other.id != 0:
				sparring.take_turn(game, other, Field.LINES[other.id % 3])
		for fight: Dictionary in game.finish_round():
			var seats: Array = fight["players"]
			if not seats.has(0):
				continue
			for event: Dictionary in fight["events"]:
				if _called(event) and event["side"] == seats.find(0):
					calls += 1
	assert(not posts.is_empty() and calls > 0 and tribes.size() >= 3)
	assert(casts.size() >= 2 and casts.values().count(casts.values()[0]) < casts.size())
	print(
		"Seat ",
		seat,
		" actions ",
		actions,
		" shifts ",
		casts,
		" entered ",
		calls,
		" posts ",
		posts,
		" tribes ",
		tribes.keys()
	)
	return true


func _called(event: Dictionary) -> bool:
	return event["type"] == "reserve" and event.get("from_hand") and Spell.LOAN in event["keywords"]


func _full_game() -> bool:
	var flow := _field.match_game(_content, Trial.SHIFT, 985)
	var bot := SimpleBot.new(Rng.derive(985, "buyer-check"))
	var last := {}
	while not flow.is_over() and flow.human_alive():
		flow.start_round()
		last = flow.session.view_for(0)
		for step: int in Bot.MAX_ACTIONS:
			if flow.human().turn_ended:
				break
			assert(flow.act(bot.choose(flow.session, flow.human())).is_empty())
		assert(flow.human().turn_ended)
		flow.finish_round()
	flow.play_out()
	assert(flow.is_over())
	var entries := {}
	for fight: Dictionary in flow.session.fights:
		for event: Dictionary in fight["events"]:
			if _called(event):
				var seat: int = fight["players"][event["side"]]
				if seat in [4, 7]:
					entries[seat] = CoreUtil.to_int(entries.get(seat, 0)) + 1
	assert(entries.size() == 2)
	var retry := _field.match_game(_content, Trial.SHIFT, 985)
	assert(retry.repeat_before(flow.turns, flow.turns.size()).is_empty())
	retry.start_round()
	assert(last == retry.session.view_for(0))
	print(
		"Finished ",
		flow.session.round_number,
		" rounds, retried shop ",
		flow.turns.size(),
		" ghost loan arrivals ",
		entries
	)
	return true
