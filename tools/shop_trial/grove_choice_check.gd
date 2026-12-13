extends SceneTree
## Check a real field and legal shop histories. Retry from either side of the choice.

const Field := preload("res://tools/shop_trial/field.gd")
const Flow := preload("res://tools/shop_trial/practice_flow.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Choice := preload("res://tools/shop_trial/grove_choice.gd")
const Keepsakes := preload("res://tools/shop_trial/grove_keepsakes.gd")
const SEED := 101

var content := Trial.content_for(Trial.SHIFT)
var field := Field.new()


func _initialize() -> void:
	assert(content.registry.has(Keepsakes.CREST))
	assert(content.registry.has(Keepsakes.STANDARD))
	assert(not Field.has_keepsakes(Trial.SHIFT, 700))
	assert(not Field.has_keepsakes(Trial.SHIFT, 900))
	assert(not Field.has_keepsakes(Trial.STAMPED, 1808))
	assert(_fixtures())
	assert(_loan())
	assert(_pivots())
	var source := Field.full_seed(SEED, PackedStringArray())
	var problem := field.generate(content, Trial.SHIFT, source)
	assert(problem == "", problem)
	assert(_opponents())
	assert(_retry())
	print("PASS: two offers, seven recorded picks, automatic buyer, exact retries and a new pick")
	quit()


func _fixtures() -> bool:
	var game := content.new_session(SEED)
	Trial.install(game, Trial.SHIFT)
	var me := game.player(0)
	me.place(game.new_unit(game.library.get_card(&"hedgerow-scout"), false), 0)
	assert(Choice.readiness(game, me, Keepsakes.CREST) == 0)
	assert(Choice.readiness(game, me, Keepsakes.HORN) == 0)
	me.shop_spells.assign([Choice.Shift.ID])
	me.shop_units.assign([&"brock-cub"])
	var spell := game.rules.spell_price(me, game.library.get_card(Choice.Shift.ID))
	me.gold = spell + game.rules.unit_price(me, game.library.get_card(&"brock-cub"))
	var pair := Choice.offers(game, me)
	assert(Keepsakes.SHELL in pair and Keepsakes.STANDARD in pair)
	assert(Choice.pivots(game, me).size() == 2)
	me.gold -= 1
	assert(Choice.pivots(game, me).is_empty())
	me.place(game.new_unit(game.library.get_card(&"needle-page"), false), 1)
	assert(Choice.readiness(game, me, Keepsakes.CREST) == 2)
	me.hand.append(game.new_unit(game.library.get_card(Choice.Shift.ID), false))
	assert(Choice.readiness(game, me, Keepsakes.SHELL) == 0)
	me.hand.append(game.new_unit(game.library.get_card(&"brock-cub"), false))
	assert(Choice.readiness(game, me, Keepsakes.SHELL) == 1)
	assert(Choice.readiness(game, me, Keepsakes.HORN) == 0)
	me.slots[0].keywords.assign([&"pigeon_guard_post", &"taunt"])
	assert(Choice.readiness(game, me, Keepsakes.HORN) == 2)
	me.place(game.new_unit(game.library.get_card(&"old-campaigner"), false), 4)
	assert(Choice.readiness(game, me, Keepsakes.HORN) == 1)
	me.slots[0].keywords.clear()
	assert(Choice.readiness(game, me, Keepsakes.HORN) == 0)
	var knight := game.new_unit(game.library.get_card(&"hedge-knight"), false)
	me.hand.append(knight)
	assert(Choice.readiness(game, me, Keepsakes.HORN) == 1)
	me.hand.erase(knight)
	me.place(knight, 2)
	assert(Choice.readiness(game, me, Keepsakes.HORN) == 2)
	me.slots[1].keywords.assign([&"pigeon_guard_post", &"taunt"])
	assert(Choice.horn_slots(game, me) == [5, 6])
	return true


func _loan() -> bool:
	var game := content.new_session(SEED)
	Trial.install(game, Trial.SHIFT)
	var me := game.player(0)
	var bee := game.new_unit(game.library.get_card(&"bumblebee"), false)
	me.place(bee, 0)
	bee.stats.renown = 10
	bee.stats.aura_attack = 4
	bee.stats.turn_attack = 3
	var spare := game.new_unit(game.library.get_card(&"territorial"), false)
	me.hand.append(spare)
	assert(Choice.readiness(game, me, Keepsakes.STANDARD) == 0)
	var donor := game.new_unit(game.library.get_card(&"toothpick-ballista"), false)
	me.place(donor, 1)
	assert(Choice.donor(me, Choice.own(spare)) == donor)
	assert(Choice.readiness(game, me, Keepsakes.STANDARD) == 2)
	assert(bee.stats.turn_attack == 3)
	assert(game.act(0, {"type": "play", "hand": 0, "slot": 2}) == "")
	assert(Choice.readiness(game, me, Keepsakes.STANDARD) == 1)
	spare.worked_this_turn = true
	assert(Choice.readiness(game, me, Keepsakes.STANDARD) == 0)
	me.place(game.new_unit(game.library.get_card(&"recruiting-sergeant"), false), 6)
	assert(Choice.readiness(game, me, Keepsakes.STANDARD) == 2)
	return true


func _pivots() -> bool:
	var game := content.new_session(SEED)
	Trial.install(game, Trial.SHIFT)
	var me := game.player(0)
	me.place(game.new_unit(game.library.get_card(&"hedgerow-scout"), false), 0)
	me.shop_units.assign([&"hedge-knight", &"needle-page"])
	me.gold = 10
	var before := game.view_for(0)
	var pair := Choice.offers(game, me)
	assert(Keepsakes.HORN in pair and Keepsakes.CREST in pair)
	assert(Choice.offers(game, me) == pair and game.view_for(0) == before)
	me.shop_units.assign([&"territorial"])
	assert(Choice.pivots(game, me).keys() == [Keepsakes.SHELL])
	while me.hand.size() < game.rules.hand_limit(me):
		me.hand.append(game.new_unit(game.library.get_card(&"sp_seek"), false))
	assert(Choice.pivots(game, me).is_empty())
	return true


func _opponents() -> bool:
	var sandbox := content.new_session(SEED)
	var choices: Array[StringName] = []
	var totals: Array[int] = []
	for seat: int in range(1, 8):
		var run := field.runs[seat]
		var other := sandbox.player(seat)
		var pick := &""
		assert(run.last_turn >= Choice.TURN)
		for turn: int in range(4, run.last_turn + 1):
			FightSnapshot.restore_player(
				run.payload_for_round(turn), other, sandbox, seat * GhostRun.UID_STRIDE
			)
			if turn == Choice.TURN:
				pick = Keepsakes.chosen(other)
				assert(pick in Keepsakes.IDS)
				choices.append(pick)
			assert(Keepsakes.chosen(other) == pick)
		totals.append(other.counter(Keepsakes.TOTAL))
	print("Restored seats 1–7 ", choices)
	print("Totals entering each final fight ", totals)
	return true


func _new_flow() -> Flow:
	var flow := field.match_game(content, Trial.SHIFT, SEED)
	assert(flow != null and flow.keepsakes_enabled)
	flow.require_keepsake_choice = true
	return flow


func _play(flow: Flow, bot: SimpleBot) -> void:
	for step: int in Bot.MAX_ACTIONS:
		if flow.human().turn_ended:
			break
		var error := flow.act(bot.choose(flow.session, flow.human()))
		assert(error.is_empty(), error)
	assert(flow.human().turn_ended)


func _retry() -> bool:
	var flow := _new_flow()
	var bot := SimpleBot.new(Rng.derive(SEED, "autoplay"))
	for turn: int in range(1, Choice.TURN):
		flow.start_round()
		assert(flow.keepsake_offers().is_empty())
		assert(flow.act({"type": "keepsake", "id": Keepsakes.HORN}) != "")
		_play(flow, bot)
		flow.finish_round()
	flow.start_round()
	var pair := flow.keepsake_offers()
	assert(pair.size() == 2 and pair[0] != pair[1])
	var before := flow.session.view_for(0)
	assert(flow.act({"type": "end_turn"}) != "")
	assert(flow.act({"type": "keepsake", "id": "unknown"}) != "")
	assert(flow.finish_round().is_empty())
	assert(flow.session.view_for(0) == before and flow.turns[4].is_empty())
	assert(flow.keepsake_offers() == pair)
	assert(flow.act({"type": "keepsake", "id": pair[1]}) == "")
	assert(flow.act({"type": "keepsake", "id": pair[0]}) != "")
	assert(flow.keepsake_offers().is_empty() and Keepsakes.chosen(flow.human()) == pair[1])
	_play(flow, bot)
	var original := flow.finish_round()
	flow.start_round()
	assert(flow.keepsake_offers().is_empty())
	var after := _new_flow()
	assert(after.repeat_before(flow.turns, 6) == "")
	assert(after.last_fight == original)
	after.start_round()
	assert(after.session.view_for(0) == flow.session.view_for(0))
	assert(Keepsakes.chosen(after.human()) == pair[1])
	for index: int in [4, 5]:
		var again := _new_flow()
		assert(again.repeat_before(flow.turns, index) == "")
		if index == 4:
			again.start_round()
			for act: Dictionary in flow.turns[3]:
				assert(again.act(act) == "")
			again.finish_round()
		again.start_round()
		assert(again.session.view_for(0) == before and again.keepsake_offers() == pair)
		assert(again.act({"type": "keepsake", "id": pair[0]}) == "")
		assert(Keepsakes.chosen(again.human()) == pair[0])
	var auto := _new_flow()
	auto.require_keepsake_choice = false
	assert(auto.repeat_before(flow.turns, 5) == "")
	auto.start_round()
	var selected := auto.auto_keepsake()
	assert(auto.act({"type": "end_turn"}) == "")
	assert(auto.turns[4].size() == 2 and Keepsakes.chosen(auto.human()) == selected)
	return true
