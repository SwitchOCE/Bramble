extends SceneTree
## Run with and without --ribbon. Exercise real sales, then open a normal
## turn-five choice against seven opponents generated with this same flag.

const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Field := preload("res://tools/shop_trial/field.gd")
const Choice := preload("res://tools/shop_trial/grove_choice.gd")
const Keeps := preload("res://tools/shop_trial/grove_keepsakes.gd")
const Ribbon := preload("res://tools/shop_trial/grove_ribbon.gd")
const CUB := &"brock-cub"
const KNIGHT := &"hedge-knight"

var content := Trial.content_for(Trial.SHIFT)
var game: GameSession
var me: PlayerState
var rival: PlayerState


func _initialize() -> void:
	quit(1)
	assert(Trial.compatible(content, Trial.SHIFT))
	assert(content.registry.has(Keeps.RIBBON) == Ribbon.enabled())
	assert(not Trial.content_for(Trial.STAMPED).registry.has(Keeps.RIBBON))
	assert(_choice())
	if Ribbon.enabled():
		assert(_sale())
		assert(_trade())
	assert(_field())
	assert(content.registry.errors.is_empty())
	var signature: String = Trial.identity(Trial.SHIFT).rules_hash
	print("PASS Black Ribbon enabled=", Ribbon.enabled(), " hash=", signature)
	quit(0)


func _start() -> void:
	game = content.new_session(175)
	Trial.install(game, Trial.SHIFT)
	game.start_round()
	me = game.player(0)
	rival = game.player(1)


func _unit(id: StringName, golden: bool = false) -> Unit:
	return game.new_unit(game.library.get_card(id), golden)


func _choice() -> bool:
	_start()
	me.place(_unit(CUB), 0)
	me.shop_units.assign([CUB])
	me.shop_spells.clear()
	me.gold = game.rules.unit_price(me, game.library.get_card(CUB))
	assert(Choice.pivots(game, me).has(Keeps.RIBBON) == Ribbon.enabled())
	me.board[0].golden = true
	assert(Choice.pivots(game, me).has(Keeps.RIBBON) == Ribbon.enabled())
	me.board[0].golden = false
	me.hand.append(_unit(CUB))
	assert(not Choice.pivots(game, me).has(Keeps.RIBBON))
	me.hand.clear()
	me.gold -= 1
	assert(not Choice.pivots(game, me).has(Keeps.RIBBON))
	me.hand.append(_unit(CUB, true))
	assert(Choice.readiness(game, me, Keeps.RIBBON) == int(Ribbon.enabled()))
	assert((Keeps.RIBBON in Choice.offers(game, me)) == Ribbon.enabled())
	assert(game.act(0, {"type": "sell", "hand": 0}) == "")
	assert(me.counter(Ribbon.MARK) == 0)
	assert(Keeps.grant(game, me, Keeps.RIBBON) == Ribbon.enabled())
	assert(Keeps.grant(game, me, Keeps.HORN) != Ribbon.enabled())
	# Two better supported options can leave the Ribbon out of the bag's first two.
	_start()
	me.place(_unit(KNIGHT), 0)
	me.place(_unit(&"hedgerow-scout"), 1)
	me.place(_unit(&"needle-page"), 2)
	assert(Keeps.RIBBON not in Choice.offers(game, me))
	return true


func _duel(trade: bool) -> void:
	_start()
	assert(Keeps.grant(game, me, Keeps.RIBBON))
	me.place(_unit(CUB), 0)
	me.place(_unit(CUB), 1)
	var first := _unit(KNIGHT)
	first.stats.set_attack = 100
	first.stats.set_health = 1 if trade else 100
	rival.place(first, 0)
	var second := _unit(&"harvest-piper")
	second.stats.set_attack = 100
	second.stats.set_health = 100
	rival.place(second, 1)
	me.hand.append(_unit(CUB, true))
	assert(game.act(0, {"type": "sell", "hand": 0}) == "")
	assert(Ribbon.marked(game.library, me.counter(Ribbon.MARK)) == CUB)


func _fight(ally: PlayerState, live: bool) -> Combat:
	var fight := Combat.create(game.geometry, game.config, game.registry, game.library, 17)
	fight.run(
		[ally.board, rival.board],
		[ally.id, rival.id],
		[ally, rival],
		[live, false],
		[ally.hand, rival.hand]
	)
	return fight


func _sale() -> bool:
	_duel(false)
	# The newer sale wipes the old name even with no matching ally left.
	me.place(_unit(KNIGHT), 2)
	assert(game.act(0, {"type": "sell", "slot": 2}) == "")
	assert(Ribbon.marked(game.library, me.counter(Ribbon.MARK)) == KNIGHT)
	assert(not _fight(me, false).bridge(0).state.has(Keeps.RIBBON))
	_duel(false)
	var ghost := game.player(2)
	var saved: Dictionary = RecordState.fight_players(game)[0]
	FightSnapshot.restore_player(saved, ghost, game, 2 * GhostRun.UID_STRIDE)
	var before: Dictionary = RecordState.fight_players(game)[2]
	for ally: PlayerState in [ghost, me]:
		var fight := _fight(ally, ally == me)
		var first := {}
		var hits := 0
		var destroyed := 0
		for event: Dictionary in fight.events:
			if event.type == "death" and event.side == 0 and first.is_empty():
				first = event
			if event.type == "trigger" and event.mechanic == Keeps.RIBBON:
				assert(event.side == 0 and event.ribbon_uid == first.uid)
				assert(event.ribbon_name == CUB and event.ribbon_victim == KNIGHT)
				hits += 1
			if event.type == "destroy" and event.uid == first.killer_uid:
				destroyed += 1
		assert(hits == 1 and destroyed == 1 and fight.bridge(0).deaths == 2)
	assert(RecordState.fight_players(game)[2] == before)
	assert(Keeps.progress(me) == "1 avenged")
	game.round_number += 1
	game.recruit.start_turn(me)
	assert(not me.counters.has(Ribbon.MARK))
	assert(not _fight(me, true).bridge(0).state.has(Keeps.RIBBON))
	return true


func _trade() -> bool:
	_duel(true)
	var fight := _fight(me, true)
	var falls: Array[int] = []
	for event: Dictionary in fight.events:
		if event.type == "death" and event.side == 0:
			falls.append(CoreUtil.to_int(event.uid))
		assert(event.get("mechanic") != Keeps.RIBBON)
	assert(falls.size() == 2 and fight.bridge(0).state[Keeps.RIBBON] == falls[0])
	assert(me.counter(Keeps.TOTAL) == 0)
	return true


func _field() -> bool:
	var field := Field.new()
	assert(field.generate(content, Trial.SHIFT, 1800) == "")
	var signature: String = Trial.identity(Trial.SHIFT).rules_hash
	assert(field.signature == signature and field.runs.size() == 7)
	var flow := field.match_game(content, Trial.SHIFT, 152)
	assert(flow != null and flow.keepsakes_enabled)
	var buyer := Field.Buyer.new()
	for turn: int in range(1, Choice.TURN):
		flow.start_round()
		buyer.take_turn(flow.session, flow.human(), Field.Buyer.PAIRS)
		flow.finish_round()
	flow.start_round()
	var pair := flow.keepsake_offers()
	assert(pair.size() == 2 and pair[0] != pair[1])
	assert((Keeps.RIBBON in pair) == Ribbon.enabled())
	assert(flow.act({"type": "keepsake", "id": Keeps.RIBBON}).is_empty() == Ribbon.enabled())
	if not Ribbon.enabled():
		assert(flow.act({"type": "keepsake", "id": pair[0]}) == "")
	assert(flow.keepsake_offers().is_empty())
	assert(Keeps.chosen(flow.human()) in pair)
	field.signature = Trial.identity(Trial.STAMPED).rules_hash
	assert(field.match_game(content, Trial.SHIFT, 152) == null)
	print("Turn 5 offers ", pair)
	return true
