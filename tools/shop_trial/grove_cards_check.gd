extends SceneTree
## Run headlessly with -s res://tools/shop_trial/grove_cards_check.gd.
## Constructed shops and boards. The buys, level, move, combat and write-back use the trial.

const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const HEAP := &"thorn_compost"
const RAIDER := &"wheat-raider"
const HEDGE := &"the-old-hedge"
const TOAD := &"bitter-toad"
const LANCER := &"hedge-lancer"
const RUNNER := &"bramble-runner"
const BROCKS: Array[StringName] = [&"thimble-sentinel", &"old-brock", &"old-brock"]
const SWARM: Array[StringName] = [&"husk-sentry", &"husk-sentry", RAIDER, RAIDER]
const OFFERS: Array[StringName] = [RAIDER, RUNNER, LANCER]

var content := Trial.content_for(Trial.SHIFT)
var game: GameSession
var player: PlayerState
var enemy: PlayerState


func _initialize() -> void:
	assert(_cards())
	assert(_golden())
	for fight_seed: int in range(1, 11):
		assert(_fork(fight_seed))
	assert(content.registry.errors.is_empty())
	print("PASS: Hedge placement, Seed, Root before Molt, goldens and two opponents on seeds 1–10")
	quit()


func _cards() -> bool:
	assert(content.errors.is_empty() and content.library.errors.is_empty())
	var table := content.display_table()
	for golden: bool in [false, true]:
		var hedge := ViewAdapter.printed_unit(content, HEDGE, golden)
		assert(hedge.tier == 6 and hedge.text == "The units in front of this have Root 1.")
		assert("spend 1 Compost" in " ".join(CardTerms.reminders(hedge, table)))
		var raider := ViewAdapter.printed_unit(content, RAIDER, golden)
		var words := "Molt.\nSeed (2 copies)." if golden else "Molt.\nSeed."
		assert(raider.tier == 2 and raider.text == words)
		assert(raider.keywords == ["locust_molt", "thorn_seed"])
		assert("Compost" in " ".join(CardTerms.reminders(raider, table)))
	for variant: String in [Trial.CONTROL, Trial.VISITORS, Trial.STAMPED]:
		var earlier := Trial.content_for(variant)
		assert(not earlier.registry.has(&"thorn_grove_hedge"))
		assert(earlier.library.get_card(HEDGE).text == "Your other Briars have Root 1.")
		assert("random enemy" in earlier.library.get_card(RAIDER).text)
	return true


func _start() -> void:
	game = content.new_session(1)
	Trial.install(game, Trial.SHIFT)
	player = game.player(0)
	enemy = game.player(1)
	player.tier = 5
	game.start_round()


func _put(side: PlayerState, id: StringName, slot: int, golden: bool = false) -> Unit:
	var unit := game.new_unit(content.library.get_card(id), golden)
	side.place(unit, slot)
	return unit


func _fight(fight_seed: int) -> Combat:
	game.end_turn(0)
	game.end_turn(1)
	var fight := Combat.create(game.geometry, game.config, game.registry, game.library, fight_seed)
	fight.run([player.board, enemy.board], [0, 1], [player, enemy], [true, false])
	assert(fight.result.reason == Combat.REASON_BOARD_EMPTY)
	return fight


## Two overlapping Hedges, one golden, still buy one return for 1 Compost.
## Three deaths add 6 entries. Molt's permanent growth reaches the recruit exactly once.
func _golden() -> bool:
	_start()
	var raider := _put(player, RAIDER, 1, true)
	_put(player, HEDGE, 4, true)
	_put(player, HEDGE, 5)
	var wall := _put(enemy, &"harvest-piper", 0)
	wall.stats.set_attack = 100
	wall.stats.set_health = 1000
	game.recruit.refresh_auras(player)
	assert(raider.view().totals.thorn_root.cost == 1)
	var fight := _fight(1)
	var returns: Array[String] = []
	for event: Dictionary in fight.events:
		if event.type == "return":
			assert(event.id == RAIDER and event.golden)
			returns.append(event.mechanic)
	assert(returns == ["thorn_root", "locust_molt"])
	assert(player.heap(HEAP).size() == 5 and raider.stats.own_attack() == 10)
	return true


## The Sentinel's 3 Attack kills the 4/2 Raider in time to pay for the Toad.
## A 4/5 Bramble Runner lives too long. Against many small bodies, buy the Lancer.
func _fork(fight_seed: int) -> bool:
	var win := _shop(fight_seed, BROCKS, RAIDER)
	assert(win.result.winner == 0 and player.heap(HEAP).size() == 1)
	var kills := 0
	for event: Dictionary in win.events:
		if event.type == "trigger" and event.mechanic == "destroy_killer":
			kills += 1
	assert(kills == 2)
	assert(_shop(fight_seed, BROCKS, RAIDER, false).result.winner == 1)
	assert(_shop(fight_seed, BROCKS, RUNNER).result.winner == 1)
	assert(_shop(fight_seed, BROCKS, LANCER).result.winner == 1)
	assert(_shop(fight_seed, BROCKS, &"level").result.winner == 1)
	assert(_shop(fight_seed, SWARM, RAIDER).result.winner == -1)
	assert(_shop(fight_seed, SWARM, LANCER).result.winner == 0)
	return true


func _shop(
	fight_seed: int, opponents: Array[StringName], pick: StringName, move: bool = true
) -> Combat:
	_start()
	_put(player, HEDGE, 4)
	var toad := _put(player, TOAD, 2)
	for i: int in opponents.size():
		_put(enemy, opponents[i], i)
	game.recruit.refresh_auras(player)
	player.gold = game.rules.upgrade_cost(player)
	for i: int in OFFERS.size():
		player.shop_units[i] = OFFERS[i]
	if pick == &"level":
		assert(game.act(0, {"type": "upgrade"}) == "")
		assert(player.tier == 6 and player.gold == 0)
	else:
		var index := player.shop_units.find(pick)
		assert(game.act(0, {"type": "buy", "index": index, "slot": 0}) == "")
		assert(player.board[0].has_mechanic(&"thorn_root"))
	if move:
		assert(game.act(0, {"type": "move", "from": 4, "to": 5}) == "")
		assert(player.board[0] == null or not player.board[0].has_mechanic(&"thorn_root"))
	assert(toad.has_mechanic(&"thorn_root") == move)
	assert(player.heap(HEAP).size() == 0)
	return _fight(fight_seed)
