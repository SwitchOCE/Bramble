extends SceneTree
## Exercise the buyer with and without a spell. Pass --understudy to check
## the opt-in recording too. The same script works with --graft.

const Field := preload("res://tools/shop_trial/field.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Understudy := preload("res://tools/shop_trial/grove_understudy.gd")
const Shift := preload("res://tools/shop_trial/shift_spells.gd")

var _content := Trial.content_for(Trial.SHIFT)


func _initialize() -> void:
	assert(_first_trade())
	assert(_reuse())
	assert(_one_fight())
	assert(_field())
	print("PASS Understudy: first trade, returning starter, same-shop cast and field")
	quit()


func _shop(gold: int) -> GameSession:
	var game := _content.new_session(44)
	Trial.install(game, Trial.SHIFT)
	var me := game.player(0)
	me.tier = 3
	game.start_round()
	me.gold = gold
	me.shop_units.fill(PlayerState.NO_CARD)
	me.shop_spells.fill(PlayerState.NO_CARD)
	var team: Array[StringName] = [
		&"grenadier-guard",
		&"hedgerow-scout",
		&"harvest-piper",
		&"thimble-captain",
		&"old-campaigner",
		&"fencing-master",
		&"lance-corporal"
	]
	for slot: int in team.size():
		me.place(game.new_unit(game.library.get_card(team[slot]), false), slot)
	return game


func _shop_turn(game: GameSession) -> void:
	var rival := Understudy.new()
	var me := game.player(0)
	rival.take_turn(game, me, Understudy.POLICY)
	assert(me.turn_ended)
	for step: Dictionary in rival.acts:
		assert(step.result == "")
	for unit: Unit in me.hand:
		assert(unit.def.id != Shift.ID)


## A cheap reservist can contribute even when none of the starters should
## be sold. The enemy has enough Attack to clear the marked slot.
func _first_trade() -> bool:
	var game := _shop(2)
	var me := game.player(0)
	var enemy := game.player(game.opponent_of(0))
	enemy.place(game.new_unit(game.library.get_card(&"ironhide-berserker"), true), 0)
	me.shop_units[0] = &"territorial"
	_shop_turn(game)
	assert(me.board_count() == 7 and me.hand.size() == 1 and me.gold == 0)
	assert(me.hand[0].def.id == &"territorial" and me.board[0].def.id == &"fencing-master")
	assert(Understudy.Post.post_of(me.slots) == 0)
	for fight: Dictionary in game.finish_round():
		var seats: Array = fight.players
		if 0 not in seats:
			continue
		for event: Dictionary in fight.events:
			if event.type == "reserve" and event.side == seats.find(0):
				return event.from_hand and event.slot == 0 and event.recruit_uid == me.hand[0].uid
	return false


func _reuse() -> bool:
	for worked: bool in [false, true]:
		var game := _shop(0)
		var me := game.player(0)
		var starter := game.new_unit(game.library.get_card(&"territorial"), false)
		me.remove_from_board(me.board[2])
		me.place(starter, 2)
		starter.worked_this_turn = worked
		_shop_turn(game)
		assert((starter in me.board) == worked)
		assert((starter in me.hand) != worked)
	return true


func _one_fight() -> bool:
	for budget: int in [3, 4]:
		var game := _shop(budget)
		var me := game.player(0)
		me.shop_units[0] = &"husk-sentry"
		me.shop_spells[0] = Shift.ID
		_shop_turn(game)
		if budget == 3:
			assert(me.gold == budget and me.hand.is_empty())
			continue
		assert(me.gold == 0 and me.hand.size() == 1 and Shift.loaned(me.hand[0]))
		assert(me.hand[0].def.id == &"husk-sentry")
		game.finish_round()
		game.start_round()
		assert(not Shift.loaned(me.hand[0]))
	return true


func _field() -> bool:
	for pinned: int in [700, 900]:
		assert(Understudy.POLICY not in Field.lineup(Trial.SHIFT, pinned))
	var source := Field.full_seed(186, [])
	var buyers := Field.lineup(Trial.SHIFT, source)
	assert(Understudy.POLICY not in Field.lineup(Trial.STAMPED, source))
	if "--understudy" not in OS.get_cmdline_user_args():
		return Understudy.POLICY not in buyers
	assert(buyers.count(Understudy.POLICY) == 1 and buyers.count("relief") == 1)
	var seat := buyers.find(Understudy.POLICY) + 1
	var field := Field.new()
	assert(field.add_run(_content, Trial.SHIFT, source, seat) == "")
	var run := field.runs[seat]
	var appearances := 0
	for turn: int in range(1, run.last_turn + 1):
		for card: Dictionary in run.payload_for_round(turn).hand:
			assert(card.def != Shift.ID)
			if card.def == &"territorial":
				appearances += 1
				break
	assert(appearances > 1)
	assert(field.add_run(_content, Trial.SHIFT, source, seat) == "")
	return run.id == field.runs[seat].id
