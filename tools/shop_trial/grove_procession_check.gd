extends SceneTree
## The same checks run with either, both or neither of the opt-in rivals.

const Field := preload("res://tools/shop_trial/field.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Procession := preload("res://tools/shop_trial/grove_procession.gd")

var _content := Trial.content_for(Trial.SHIFT)


func _initialize() -> void:
	assert(_formation())
	assert(_field())
	print("PASS Procession: two returns, neighbouring Renown and independent field streams")
	quit()


## A Skin-shedder between two allies can give a second Molt to a Sentry.
## The same Sergeant should see both returns in the front left slot.
func _formation() -> bool:
	var game := _content.new_session(44)
	Trial.install(game, Trial.SHIFT)
	game.start_round()
	var me := game.player(0)
	me.gold = 0
	var team: Array[StringName] = [
		&"colour-sergeant", &"husk-sentry", &"skin-shedder", &"wheat-raider"
	]
	for slot: int in team.size():
		me.place(game.new_unit(game.library.get_card(team[slot]), false), slot)
	var enemy := game.player(game.opponent_of(0))
	for i: int in 4:
		enemy.place(game.new_unit(game.library.get_card(&"fencing-master"), true), i)
	var rival := Procession.new()
	rival.take_turn(game, me, Procession.POLICY)
	assert(me.turn_ended)
	for step: Dictionary in rival.acts:
		assert(step.result == "")
	assert(me.board[0].def.id == &"husk-sentry" and me.board[1].def.id == &"skin-shedder")
	assert(me.board[2].def.id == &"wheat-raider" and me.board[4].def.id == &"colour-sergeant")
	var returns := 0
	for fight: Dictionary in game.finish_round():
		var seats: Array = fight.players
		if 0 not in seats:
			continue
		for event: Dictionary in fight.events:
			if event.type == "return" and event.side == seats.find(0) and event.slot == 0:
				assert(event.id == "husk-sentry")
				returns += 1
	return returns == 2 and me.slots[0].renown == 6


func _field() -> bool:
	for pinned: int in [700, 900]:
		assert(Procession.POLICY not in Field.lineup(Trial.SHIFT, pinned))
	var source := Field.full_seed(181, [])
	assert(Procession.POLICY not in Field.lineup(Trial.STAMPED, source))
	var args := OS.get_cmdline_user_args()
	var buyers := Field.lineup(Trial.SHIFT, source)
	assert(buyers.count(Field.Understudy.POLICY) == int("--understudy" in args))
	if "--procession" not in args:
		return Procession.POLICY not in buyers and buyers.count(Field.Buyer.LEVELS) == 2
	assert(buyers.count(Procession.POLICY) == 1 and buyers.count(Field.Buyer.LEVELS) == 1)
	var seat := buyers.find(Procession.POLICY) + 1
	var field := Field.new()
	assert(field.add_run(_content, Trial.SHIFT, source, seat) == "")
	var first := field.runs[seat]
	assert(field.add_run(_content, Trial.SHIFT, source, seat) == "")
	return first.id == field.runs[seat].id
