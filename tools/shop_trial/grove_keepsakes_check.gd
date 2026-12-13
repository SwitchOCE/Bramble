extends SceneTree
## Run headlessly with -s res://tools/shop_trial/grove_keepsakes_check.gd.
## Constructed fixtures. Both purchases in the fork are ordinary shop actions.

const Keeps := preload("res://tools/shop_trial/grove_keepsakes.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Locust := preload("res://src/content/locust/lib/locust.gd")
const KNIGHT := &"hedge-knight"
const RESERVE := &"territorial"

var content := Trial.content_for(Trial.SHIFT)
var game: GameSession
var me: PlayerState
var other: PlayerState


func _initialize() -> void:
	assert(_choice())
	assert(_horn())
	assert(_post())
	assert(_mother())
	assert(_shell())
	assert(_crest())
	assert(_snapshots())
	assert(_fork())
	assert(_seventh())
	assert(content.registry.errors.is_empty())
	print("PASS: three Keepsakes, trigger limits, live and recorded sides, purchase and placement")
	quit()


func _start(id: StringName = &"") -> void:
	game = content.new_session(1)
	Trial.install(game, Trial.SHIFT)
	game.start_round()
	me = game.player(0)
	other = game.player(1)
	if not id.is_empty():
		assert(Keeps.grant(game, me, id))


func _put(side: PlayerState, id: StringName, slot: int) -> Unit:
	var unit := game.new_unit(game.library.get_card(id), false)
	if slot < 0:
		side.hand.append(unit)
	else:
		side.place(unit, slot)
	return unit


func _wall() -> void:
	var wall := _put(other, &"harvest-piper", 0)
	wall.stats.set_attack = 100
	wall.stats.set_health = 1000


func _fight(fight_seed: int = 1) -> Combat:
	game.recruit.refresh_auras(me)
	game.recruit.refresh_auras(other)
	var f := Combat.create(game.geometry, game.config, game.registry, game.library, fight_seed)
	f.run([me.board, other.board], [0, 1], [me, other], [true, false], [me.hand, other.hand])
	return f


func _triggers(fight: Combat, id: StringName, side: int = 0) -> int:
	var count := 0
	for event: Dictionary in fight.events:
		if event.type == "trigger" and event.side == side and event.mechanic == id:
			count += 1
	return count


func _choice() -> bool:
	_start()
	assert(Keeps.chosen(me) == &"" and Keeps.progress(me) == "")
	assert(not Keeps.grant(game, me, &"thorn_seed") and Keeps.info(&"unknown").is_empty())
	var plain := Trial.content_for(Trial.STAMPED).new_session(1)
	for id: StringName in Keeps.IDS:
		assert(not plain.registry.has(id) and not Keeps.grant(plain, plain.player(0), id))
		assert(not Keeps.grant(game, plain.player(0), id))
		var card := Keeps.info(id)
		assert(
			game.library.has(StringName(str(card.art))) and card.text != "" and card.detail != ""
		)
	assert(Keeps.grant(game, me, Keeps.HORN))
	assert(not Keeps.grant(game, me, Keeps.HORN) and not Keeps.grant(game, me, Keeps.CREST))
	assert(Keeps.chosen(other) == &"" and Keeps.chosen(me) == Keeps.HORN)
	return true


func _horn() -> bool:
	_start(Keeps.HORN)
	_put(me, KNIGHT, 1)
	_wall()
	other.board[0].stats.set_attack = 1
	var once := _fight()
	assert(_triggers(once, Keeps.HORN) == 1 and _hoppers(once) == [4, 5])
	assert(Keeps.progress(me) == "2 Hoppers called")
	assert(game.act(0, {"type": "move", "from": 1, "to": 3}).is_empty())
	assert(_hoppers(_fight()) == [6] and Keeps.progress(me) == "3 Hoppers called")
	assert(game.act(0, {"type": "move", "from": 3, "to": 6}).is_empty())
	assert(_triggers(_fight(), Keeps.HORN) == 0 and me.counter(Keeps.TOTAL) == 3)
	_start(Keeps.HORN)
	_put(me, KNIGHT, 0)
	_wall()
	other.board[0].stats.set_attack = 1
	game.config.combat_trigger_limit = 1
	assert(_fight().result.reason == Combat.REASON_TRIGGER_LIMIT)
	assert(me.counter(Locust.TIDE) == 0 and me.counter(Keeps.TOTAL) == 0)
	return true


func _hoppers(fight: Combat) -> Array[int]:
	var slots: Array[int] = []
	for event: Dictionary in fight.events:
		if event.type == "summon" and event.side == 0 and event.id == "hopper":
			slots.append(CoreUtil.to_int(event.slot))
	return slots


func _post() -> bool:
	_start(Keeps.HORN)
	_wall()
	other.board[0].stats.set_attack = 1
	var guard := _put(me, &"grenadier-guard", 6)
	var mark := {"type": "ability", "uid": guard.uid, "mechanic": "pigeon_grenadier", "target": 1}
	assert(game.act(0, mark).is_empty())
	assert(_triggers(_fight(), Keeps.HORN) == 0)
	_put(me, &"old-campaigner", 1)
	_put(me, &"sett-shield-bearer", 5)
	assert(_hoppers(_fight()) == [4] and Keeps.progress(me) == "1 Hopper called")
	_put(me, &"relic-seeker", 4)
	var blocked := _fight()
	assert(_triggers(blocked, Keeps.HORN) == 0 and _hoppers(blocked).is_empty())
	assert(me.counter(Keeps.TOTAL) == 1 and me.counter(Locust.TIDE) == 0)
	return true


func _mother() -> bool:
	_start(Keeps.HORN)
	_wall()
	other.board[0].stats.set_attack = 1
	_put(me, &"home-guard", 1)
	_put(me, &"mother-of-thousands", 6)
	var slots := _hoppers(_fight())
	assert(slots.size() == 4 and slots[0] == 4 and slots[1] == 5)
	assert(me.counter(Keeps.TOTAL) == 4 and me.counter(Locust.TIDE) == 0)
	return true


func _shell() -> bool:
	_start(Keeps.SHELL)
	_wall()
	_put(me, &"green-recruit", 0)
	var sentry := _put(me, &"husk-sentry", -1)
	assert(sentry.grant(game.registry, &"pigeon_reserve"))
	var second := _put(me, RESERVE, -1)
	var fight := _fight()
	assert(fight.arrivals.called[0] == 2 and _triggers(fight, Keeps.SHELL) == 1)
	assert(_triggers(fight, Locust.MOLT) == 2 and sentry.stats.own_attack() == 7)
	assert(not second.has_mechanic(Locust.MOLT) and Keeps.progress(me) == "1 Molt granted")
	_start(Keeps.SHELL)
	_wall()
	_put(me, &"green-recruit", 0)
	_put(me, &"recruiting-sergeant", 4)
	var private_call := _fight()
	assert(_triggers(private_call, &"pigeon_recruiting_sergeant") > 0)
	assert(_triggers(private_call, Keeps.SHELL) == 0 and me.counter(Keeps.TOTAL) == 0)
	_start(Keeps.SHELL)
	_wall()
	_put(me, &"bramble-runner", 0)
	_put(me, &"air-marshal", 4)
	var first := _put(me, RESERVE, -1)
	_put(me, RESERVE, -1)
	var charge := _fight()
	assert(_triggers(charge, &"pigeon_air_marshal") > 0 and _triggers(charge, Keeps.SHELL) == 1)
	assert(_triggers(charge, Locust.MOLT) == 1 and first.stats.own_attack() == 7)
	return true


func _crest() -> bool:
	_start(Keeps.CREST)
	_wall()
	_put(me, &"horde-runner", 0)
	_put(me, &"widow-thimble", 4)
	_put(me, &"needle-sister", 5)
	var fight := _fight()
	assert(_triggers(fight, &"mouse_hand_me_down") > 0 and _triggers(fight, Keeps.CREST) == 2)
	assert(me.slots[4].renown == 2 and me.slots[5].renown == 2 and me.slots[0].renown == 0)
	assert(fight.bridge(0).slot(4).renown == 0 and Keeps.progress(me) == "+4 Renown")
	_start(Keeps.CREST)
	_put(me, &"hedgerow-scout", 0)
	_put(other, &"harvest-piper", 0)
	assert(_triggers(_fight(), Keeps.CREST) == 0 and me.counter(Keeps.TOTAL) == 0)
	return true


func _snapshots() -> bool:
	for id: StringName in Keeps.IDS:
		_start(id)
		_put(me, KNIGHT, 0)
		_put(me, &"hedgerow-scout", 1)
		_put(me, &"harvest-piper", 5)
		_put(me, RESERVE, -1)
		var saved: Dictionary = RecordState.fight_players(game)[0]
		FightSnapshot.restore_player(saved, other, game, GhostRun.UID_STRIDE)
		assert(Keeps.chosen(other) == id)
		game.recruit.refresh_auras(other)
		var before: Dictionary = RecordState.fight_players(game)[1]
		var fight := _fight()
		assert(_triggers(fight, id, 1) > 0)
		assert(RecordState.fight_players(game)[1] == before and other.counter(Keeps.TOTAL) == 0)
	return true


func _fork() -> bool:
	for fight_seed: int in range(1, 11):
		assert(_buy(Keeps.HORN, KNIGHT, true, fight_seed) == 0)
		assert(_buy(Keeps.SHELL, KNIGHT, true, fight_seed) == -1)
		assert(_buy(Keeps.SHELL, RESERVE, false, fight_seed) == 0)
		var held := 0 if fight_seed in [3, 9] else -1
		assert(_buy(Keeps.HORN, RESERVE, false, fight_seed) == held)
		var starter := -1 if fight_seed in [4, 5, 9, 10] else 0
		assert(_buy(Keeps.SHELL, RESERVE, true, fight_seed) == starter)
	return true


func _buy(id: StringName, card: StringName, deploy: bool, fight_seed: int) -> int:
	_start(id)
	_put(me, &"bramble-runner", 1)
	_put(me, &"green-recruit", 2)
	_put(other, RESERVE, 0)
	_put(other, RESERVE, 1)
	me.shop_units[0] = KNIGHT
	me.shop_units[1] = RESERVE
	me.gold = 2
	var purchase := {"type": "buy", "index": me.shop_units.find(card)}
	if deploy:
		purchase["slot"] = 0
	assert(game.act(0, purchase).is_empty() and me.gold == 0)
	var fight := _fight(fight_seed)
	assert(fight.result.reason == Combat.REASON_BOARD_EMPTY)
	return fight.result.winner


## Six starters and a back-row Squire count the same for Outnumbered. A free B1
## lets the Horn call a Hopper. Mother's spare one can't fit and gives Tide.
func _seventh() -> bool:
	for foe: StringName in [&"hedge-lancer", &"fencing-master"]:
		for deploy: bool in [true, false]:
			_start(Keeps.HORN)
			_put(me, KNIGHT, 0)
			_put(me, &"green-recruit", 1)
			_put(me, &"wheat-raider", 2)
			_put(me, &"green-recruit", 3)
			_put(me, &"mother-of-thousands", 5)
			_put(me, &"brood-mother", 6)
			_put(other, foe, 0)
			_put(other, foe, 1)
			_put(other, &"husk-sentry", 2)
			_put(other, RESERVE, 3)
			_put(other, &"brock-cub", 4)
			_put(other, &"harvest-piper", 5)
			_put(me, &"relic-seeker", -1)
			if deploy:
				assert(game.act(0, {"type": "play", "hand": 0, "slot": 4}).is_empty())
			var fight := _fight(3)
			assert(fight.result.outnumbered_by == [0, 0])
			assert(_triggers(fight, Keeps.HORN) == (0 if deploy else 1))
			assert(me.counter(Keeps.TOTAL) == (0 if deploy else 1))
			assert(me.counter(Locust.TIDE) == (1 if deploy else 2))
			var wins := deploy == (foe == &"fencing-master")
			assert(fight.result.winner == (0 if wins else 1))
	return true
