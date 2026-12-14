extends SceneTree
## Play only. Buy, cast, combine and fight through the regular table and replay APIs.

const Trial := preload("res://src/table/trial_recruit.gd")
const Spells := preload("res://src/table/first_spells.gd")
const Practice := preload("res://src/table/practice_flow.gd")
const TURN := Spells.ABOUT_TURN
const COAT := Spells.BURR_COAT
const FALLOW := Spells.FALLOW
const SCOUT := &"hedgerow-scout"
const BENCH := &"territorial"

var content := Trial.content_for(Trial.SHIFT, true)
var game: GameSession
var me: PlayerState
var rival: PlayerState


func _initialize() -> void:
	quit(1)
	assert(content.errors.is_empty() and content.registry.errors.is_empty())
	assert(_offers_and_targets())
	assert(_swap())
	assert(_coat())
	assert(_root())
	assert(_triples())
	assert(_sale())
	assert(_fallow())
	assert(_recorded())
	assert(_retry())
	assert(content.registry.errors.is_empty())
	print("PASS: About Turn, Burr Coat and Fallow, including triples, replay, ghosts and retry")
	quit(0)


func _flow(seed_value: int, runs: Dictionary = {}) -> Practice:
	var flow := Practice.new()
	flow.content = content
	flow.game_seed = seed_value
	flow.session = content.new_async_session(seed_value, runs)
	Trial.install(flow.session, Trial.SHIFT, true)
	return flow


func _start() -> void:
	game = _flow(72).session
	game.start_round()
	me = game.player(0)
	me.tier = 2
	me.gold = 30
	rival = game.player(game.opponent_of(0))


func _put(player: PlayerState, id: StringName, slot: int) -> Unit:
	var unit := game.new_unit(game.library.get_card(id), false)
	if slot < 0:
		player.hand.append(unit)
	else:
		player.place(unit, slot)
	return unit


func _wall() -> void:
	var wall := _put(rival, BENCH, 0)
	wall.stats.set_attack = 100
	wall.stats.set_health = 1000


func _fight() -> Dictionary:
	for fight: Dictionary in game.finish_round():
		if 0 in fight.players:
			return fight
	return {}


func _side(fight: Dictionary) -> int:
	var pair: Array = fight.players
	return pair.find(0)


func _events(fight: Dictionary, kind: String) -> Array[Dictionary]:
	var matches: Array[Dictionary] = []
	for event: Dictionary in fight.events:
		if event.type == kind and event.get("side", -1) == _side(fight):
			matches.append(event)
	return matches


## Neither making the drag preview nor a refused purchase can change the player.
func _buy(id: StringName) -> bool:
	me.shop_spells[0] = id
	var before := me.view()
	var def := game.library.get_card(id)
	var preview := Unit.create(def, -1, false, game.registry, game.config.stat_max)
	var kind := game.recruit.play_target_of(preview)
	var targets := game.recruit.targets_for(me, kind, preview)
	assert(game.act(0, {"type": "buy", "spell": true, "index": 0, "target": 99}) != "")
	assert(me.view() == before)
	assert(game.act(0, {"type": "buy", "spell": true, "index": 0}) == "")
	assert(me.hand[-1].def == def and me.gold == before.gold - def.cost)
	assert(me.shop_spells[0] == PlayerState.NO_CARD)
	return game.recruit.targets_for(me, kind, me.hand[-1]) == targets


func _cast(id: StringName, target: int) -> bool:
	return (
		_buy(id)
		and game.act(0, {"type": "play", "hand": me.hand.size() - 1, "target": target}) == ""
	)


func _offers_and_targets() -> bool:
	_start()
	var study := Trial.content_for(Trial.SHIFT)
	var unit := _put(me, SCOUT, 0)
	var bench := _put(me, BENCH, -1)
	me.gold = 0
	me.shop_spells[0] = TURN
	var unpaid := me.view()
	assert(game.act(0, {"type": "buy", "spell": true, "index": 0}) != "")
	assert(me.view() == unpaid)
	me.gold = 30
	for id: StringName in [TURN, COAT, FALLOW]:
		assert(not study.library.has(id) and game.spell_odds.weight_of(id) > 0)
		var face := ViewAdapter.card_from_id(content, game, String(id))
		assert(face.spell and CoreUtil.to_array(face.reminders).size() == 2)
		assert(face.tier == (2 if id == FALLOW else 1) and face.cost == face.tier)
		assert(face.target_kind == ("slot" if id == FALLOW else "unit"))
		var good := 1 if id == FALLOW else unit.uid
		assert(_cast(id, good))
		assert(_buy(id))
		var index := me.hand.size() - 1
		var before := me.view()
		var bad := 0 if id == FALLOW else bench.uid
		for invalid: int in [-1, bad, good, 99]:
			assert(game.act(0, {"type": "play", "hand": index, "target": invalid}) != "")
			assert(me.view() == before)
		for action: Dictionary in game.legal_actions(0):
			if action.type == "play" and action.hand == index:
				assert(id == FALLOW and action.target in [2, 3, 4, 5, 6])
	return true


## The loan stays Health. Temporary recruit buffs expire before the swap, and
## a permanent end-of-turn buff still counts even though the spell came first.
func _swap() -> bool:
	_start()
	var donor := _put(me, SCOUT, 0)
	var squire := _put(me, &"sett-shield-bearer", 4)
	me.slots[0].renown = 7
	donor.stats.turn_attack = 50
	donor.stats.turn_health = 60
	assert(_cast(TURN, donor.uid))
	var preview := Spells.swapped(donor.stats)
	assert(preview.attack() == 17 and preview.max_health() == 18)
	assert(donor.stats.turn_attack == 50 and donor.stats.turn_health == 60)
	assert(squire.grant_effect(game.registry, &"end_turn_buff", {"attack": 2, "health": 5}))
	var fight := _fight()
	var replay := FightReplay.start({"you_side": _side(fight)}, {})
	replay.apply(CoreUtil.to_dict(fight.events[0]))
	var shown: Dictionary = replay.boards[_side(fight)][0]
	assert(shown.attack == 22 and shown.health == 20)
	assert(donor.stats.own_attack() == 5 and donor.stats.own_health() == 15)
	game.start_round()
	assert(not donor.has_mechanic(Spells.SWAP) and donor.attack() == 12)
	_start()
	donor = _put(me, SCOUT, 0)
	donor.stats.set_attack = 0
	assert(_cast(TURN, donor.uid))
	fight = _fight()
	var opening: Dictionary = fight.events[0].boards[_side(fight)][0]
	return opening.attack == 10 and opening.health == 1


func _coat() -> bool:
	for id: StringName in [&"nettle-sprout", &"lone-hawthorn"]:
		_start()
		var unit := _put(me, id, 0)
		var other := _put(me, BENCH, 1)
		unit.stats.set_attack = 0
		other.stats.set_attack = 0
		var guard := unit.has_mechanic(&"taunt")
		var thorns: int = unit.view().totals.thorn_thorns.amount
		assert(_cast(COAT, unit.uid))
		assert(unit.has_mechanic(&"taunt") and not other.has_mechanic(&"taunt"))
		assert(unit.view().totals.thorn_thorns.amount == thorns + 4)
		var attacker := _put(rival, BENCH, 0)
		attacker.stats.set_health = thorns + 4
		var fight := _fight()
		assert(fight.players[fight.result.winner] == 0 and _events(fight, "damage").is_empty())
		assert(_events(fight, "trigger").size() == 1)
		game.start_round()
		assert(unit.has_mechanic(&"taunt") == guard)
		assert(unit.view().totals.thorn_thorns.amount == thorns)
	return true


func _root() -> bool:
	_start()
	_wall()
	var unit := _put(me, &"nettle-skirmisher", 0)
	me.heap(&"thorn_compost").add(SCOUT, 1)
	assert(_cast(TURN, unit.uid) and _cast(COAT, unit.uid))
	var fight := _fight()
	var opening: Dictionary = fight.events[0].boards[_side(fight)][0]
	assert(opening.attack == 10 and opening.health == 4)
	var back := _events(fight, "return")[0]
	assert(back.attack == 4 and back.health == 10)
	return "taunt" in back.keywords and back.totals.thorn_thorns.amount == 8


func _triples() -> bool:
	for copies: int in [1, 2]:
		_start()
		for i: int in 2:
			var unit := _put(me, SCOUT, i)
			unit.stats.perm_health = 2
			if i < copies:
				assert(_cast(TURN, unit.uid) and _cast(COAT, unit.uid))
		me.shop_units[0] = SCOUT
		assert(game.act(0, {"type": "buy", "index": 0}) == "")
		var golden := me.hand[0]
		assert(golden.golden and golden.attack() == 6 and golden.health() == 24)
		assert(game.act(0, {"type": "play", "hand": 0, "slot": 0}) == "")
		assert(Spells.targets(me, TURN).is_empty() and Spells.targets(me, COAT).is_empty())
		for spell: StringName in [TURN, COAT]:
			assert(_buy(spell))
			var before := me.view()
			var play := {"type": "play", "hand": me.hand.size() - 1, "target": golden.uid}
			assert(game.act(0, play) != "" and me.view() == before)
		var fight := _fight()
		var opening: Dictionary = fight.events[0].boards[_side(fight)][0]
		assert(opening.attack == 24 and opening.health == 6)
		assert(opening.totals.thorn_thorns.amount == 4)
		game.start_round()
		assert(not golden.has_mechanic(&"taunt") and not golden.has_mechanic(Spells.SWAP))
		assert("thorn_thorns" not in golden.view().totals)
		assert(golden.attack() == 6 and golden.health() == 24)
	return true


func _sale() -> bool:
	_start()
	me.shop_units[0] = SCOUT
	assert(game.act(0, {"type": "buy", "index": 0, "slot": 0}) == "")
	var sold := me.board[0]
	assert(_cast(TURN, sold.uid) and _cast(COAT, sold.uid))
	assert(game.act(0, {"type": "sell", "slot": 0}) == "")
	assert(me.find_uid(sold.uid) == null)
	me.shop_units[0] = SCOUT
	assert(game.act(0, {"type": "buy", "index": 0, "slot": 0}) == "")
	var fresh := me.board[0]
	assert(Spells.targets(me, TURN) == [fresh.uid] and Spells.targets(me, COAT) == [fresh.uid])
	assert(_buy(TURN))
	var before := me.view()
	assert(game.act(0, {"type": "play", "hand": 0, "target": sold.uid}) != "")
	assert(me.view() == before)
	var fight := _fight()
	var opening: Dictionary = fight.events[0].boards[_side(fight)][0]
	assert(opening.attack == 3 and opening.health == 10)
	return "taunt" not in opening.keywords and "thorn_thorns" not in opening.totals


## A Hopper arrives, dies, and a reserve steps in. Only the starting board
## decides the payout. A different mark is occupied when this fight starts.
func _fallow() -> bool:
	_start()
	_wall()
	_put(me, &"sky-darkener", 0).stats.set_attack = 0
	var runner := _put(me, BENCH, 2)
	assert(_cast(TURN, runner.uid) and _cast(COAT, runner.uid))
	assert(game.act(0, {"type": "to_hand", "slot": 2}) == "")
	me.slots[1].keywords.assign([&"pigeon_guard_post", &"taunt"])
	me.slots[1].renown = 3
	for slot: int in [1, 2, 6]:
		assert(_cast(FALLOW, slot))
	_put(me, SCOUT, 6)
	assert(game.act(0, {"type": "move", "from": 6, "to": 2}) == "")
	var fight := _fight()
	assert(_events(fight, "summon")[0].slot == 1)
	var reserve := _events(fight, "reserve")[0]
	assert(reserve.slot == 1 and reserve.renown == 3)
	assert(reserve.attack == 8 and reserve.health == 10)
	assert(reserve.totals.thorn_thorns.amount == 4)
	assert(me.slots[1].renown == 3 and me.slots[2].renown == 0)
	game.start_round()
	assert(me.slots[1].renown == 8 and me.slots[2].renown == 0 and me.slots[6].renown == 5)
	assert(me.slots[1].keywords == [&"pigeon_guard_post", &"taunt"])
	assert(not runner.has_mechanic(Spells.SWAP) and not runner.has_mechanic(Spells.COAT))
	game.finish_round()
	game.start_round()
	return me.slots[1].renown == 8 and me.slots[6].renown == 5


## Exercise the writer, JSON reader and shifted UID seat, including the
## next-turn board. Replaying a saved board must leave its payload intact.
func _recorded() -> bool:
	_start()
	var unit := _put(me, SCOUT, 0)
	assert(_cast(TURN, unit.uid) and _cast(COAT, unit.uid) and _cast(FALLOW, 1))
	var turns: Array[Dictionary] = []
	for turn: int in [1, 2]:
		game.end_turn(0)
		var payload: Dictionary = RecordState.fight_players(game)[0]
		(
			turns
			. append(
				{
					"turn": turn,
					"tier": me.tier,
					"health": me.health,
					"armor": me.armor,
					"gold": me.gold,
					"acts": [],
					"payload": payload,
				}
			)
		)
		game.finish_round()
		game.start_round()
	var header := {
		"recipe": content.new_session(72).record_recipe,
		"build": RecordBuild.identity(),
		"mode": "live",
		"seed": "72",
	}
	var metadata := {"label": "Spells", "player": "trial", "made": "local-trial"}
	var cut := GhostRunWriter._encode(
		header, GhostJson.encode(turns).sha256_text(), turns, game, metadata
	)
	assert(cut.ok)
	var data: PackedByteArray = cut.bytes
	var read := GhostRun.parse(data, game.library, game.registry)
	assert(read.ok)
	var run: GhostRun = read.run
	var before := run.payload_for_round(1)
	var seats := {}
	for seat: int in range(1, 8):
		seats[seat] = run
	var flow := _flow(72, seats)
	for turn: int in [1, 2]:
		flow.start_round()
		var fight := flow.finish_round()
		var side: int = 1 - fight.you_side
		var start: Dictionary = fight.events[0]
		var other: Dictionary = start.boards[side][0]
		assert(other.recruit_uid == unit.uid + fight.opponent * GhostRun.UID_STRIDE)
		if turn == 1:
			assert(other.attack == 10 and other.health == 3 and "taunt" in other.keywords)
			assert(other.totals.thorn_thorns.amount == 4 and start.slots[side][1].renown == 0)
		else:
			assert(other.attack == 3 and other.health == 10 and "taunt" not in other.keywords)
			assert("thorn_thorns" not in other.totals and start.slots[side][1].renown == 5)
	return run.payload_for_round(1) == before


## No rigged offers. Rebuild the second shop from accepted actions alone.
func _retry() -> bool:
	for seed_value: int in range(1, 33):
		var flow := _flow(seed_value)
		flow.start_round()
		var player := flow.human()
		if player.shop_spells[0] not in [TURN, COAT]:
			continue
		assert(flow.act({"type": "buy", "index": 0, "slot": 0}) == "")
		assert(flow.act({"type": "buy", "index": 0, "spell": true}) == "")
		assert(flow.act({"type": "play", "hand": 0, "target": player.board[0].uid}) == "")
		flow.finish_round()
		flow.start_round()
		var retry := _flow(seed_value)
		assert(retry.repeat_before(flow.turns, 2) == "")
		retry.start_round()
		return retry.turns == flow.turns and retry.human().view() == player.view()
	return false
