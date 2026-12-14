extends GutTest
## Market-only offers, live combat and a retry from accepted actions.

const Trial := preload("res://src/table/trial_recruit.gd")
const Practice := preload("res://src/table/practice_flow.gd")
const Spells := preload("res://src/table/late_spells.gd")
const TOLL := Spells.HEDGE_TOLL
const LOG := Spells.NURSE_LOG
const CHORUS := Spells.DAWN_CHORUS
const COMPOST := Spells.Compost.HEAP
const SCOUT := &"hedgerow-scout"
const ADDER := &"heath-adder"
const RAIDER := &"wheat-raider"
const RUNNER := &"territorial"
const STUMP := &"old-stump"
const STRIPPER := &"orchard-stripper"
const DIRGE := &"dirge-singer"
const WARDEN := &"gate-warden"
const TOAD := &"bitter-toad"

var content: GameContent
var game: GameSession
var me: PlayerState
var rival: PlayerState


func before_all() -> void:
	content = Trial.content_for(Trial.SHIFT, true)


func _flow(seed_value: int) -> Practice:
	var flow := Practice.new()
	flow.content = content
	flow.game_seed = seed_value
	flow.session = content.new_async_session(seed_value, {})
	Trial.install(flow.session, Trial.SHIFT, true)
	return flow


func _start() -> void:
	game = _flow(72).session
	game.start_round()
	me = game.player(0)
	me.tier = 5
	me.gold = 30
	(game.rules as Trial.ShiftRules).begin(me)
	rival = game.player(game.opponent_of(0))


func _put(player: PlayerState, id: StringName, slot: int) -> Unit:
	var unit := game.new_unit(game.library.get_card(id), false)
	if slot < 0:
		player.hand.append(unit)
	else:
		player.place(unit, slot)
	return unit


func _buy(id: StringName) -> bool:
	me.shop_spells[0] = id
	var before := me.view()
	var def := game.library.get_card(id)
	var preview := Unit.create(def, -1, false, game.registry, game.config.stat_max)
	var kind := game.recruit.play_target_of(preview)
	var targets := game.recruit.targets_for(me, kind, preview)
	assert_true(me.view() == before)
	assert_true(game.act(0, {"type": "buy", "spell": true, "index": 0}) == "")
	assert_same(me.hand[-1].def, def)
	assert_eq(me.gold, CoreUtil.to_int(before.gold) - def.cost)
	return game.recruit.targets_for(me, kind, me.hand[-1]) == targets


func _play(target: int) -> String:
	return game.act(0, {"type": "play", "hand": me.hand.size() - 1, "target": target})


func _miss(target: int) -> bool:
	var before := me.view()
	return _play(target) != "" and before == me.view()


func _cast(id: StringName, target: int) -> bool:
	return _buy(id) and _play(target) == ""


func _fight(player: PlayerState, live: bool = true, seed_value: int = 1) -> Combat:
	var combat := Combat.create(game.geometry, game.config, game.registry, game.library, seed_value)
	combat.run(
		[player.board, rival.board],
		[player.id, rival.id],
		[player, rival],
		[live, false],
		[player.hand, rival.hand]
	)
	return combat


func _triggers(combat: Combat, id: StringName) -> Array[int]:
	var slots: Array[int] = []
	for event: Dictionary in combat.events:
		if event.type == "trigger" and event.side == 0 and event.mechanic == id:
			slots.append(CoreUtil.to_int(event.slot))
	return slots


func test_late_offers_keep_their_targets_and_lobby() -> void:
	_start()
	var study := Trial.content_for(Trial.SHIFT)
	var locusts := content.new_session(72, ["Locust"])
	assert_true(locusts.spell_odds.weight_of(TOLL) == 0)
	for id: StringName in Spells.IDS:
		assert_true(not study.library.has(id) and game.spell_odds.weight_of(id) > 0)
		var face := ViewAdapter.card_from_id(content, game, String(id))
		assert_true(CoreUtil.to_bool(face.spell))
		assert_eq(CoreUtil.to_array(face.reminders).size(), 2)
		var which := Spells.IDS.find(id)
		assert_eq(CoreUtil.to_int(face.tier), 3 if id == TOLL else 4)
		assert_eq(CoreUtil.to_int(face.cost), CoreUtil.to_int([5, 3, 4][which]))
		assert_eq(str(face.target_kind), str(["shop", "slot", "unit"][which]))
		me.gold = 0
		me.shop_spells[0] = id
		var before := me.view()
		assert_true(game.act(0, {"type": "buy", "spell": true, "index": 0}) != "")
		assert_true(me.view() == before)


func test_toll_takes_the_centre_and_composts_both_neighbours() -> void:
	_start()
	var briar := _put(me, &"sweetbriar", 0)
	me.shop_units.assign([SCOUT, STRIPPER, ADDER, WARDEN, RUNNER])
	assert_true(_buy(TOLL))
	assert_true(Spells.targets(me, TOLL, game.geometry) == [1, 2, 3])
	assert_true(_miss(-1) and _miss(0) and _miss(4) and _miss(5))
	me.shop_units[1] = PlayerState.NO_CARD
	assert_true(_miss(2) and Spells.targets(me, TOLL, game.geometry) == [3])
	me.shop_units[1] = STRIPPER
	assert_true(_play(2) == "")
	assert_true(me.shop_units == [SCOUT, &"", &"", &"", RUNNER])
	assert_true(me.hand.size() == 1 and me.hand[0].def.id == ADDER and not me.hand[0].is_bought())
	assert_true(
		(
			me.heap(COMPOST).view()
			== [{"id": String(STRIPPER), "tier": 4}, {"id": String(WARDEN), "tier": 3}]
		)
	)
	assert_true(briar.attack() == 5 and briar.health() == 9)
	assert_true(game.act(0, {"type": "play", "hand": 0, "slot": 1}) == "")
	assert_eq(CoreUtil.to_int(Trial.economy(game, me).pending), 0)
	assert_true(game.act(0, {"type": "sell", "slot": 1}) == "")
	assert_true(me.heap(COMPOST).size() == 2)


func test_toll_ends_a_route_and_can_finish_a_triple() -> void:
	_start()
	var trail := game.rules as Trial.Trail
	trail.open_shop(game, me, [])
	var route: Dictionary = trail.state(me).trail
	var middle := clampi(CoreUtil.to_int(route.slot), 1, 3)
	assert_true(_cast(TOLL, middle))
	assert_true(
		not trail.state(me).has("trail") and me.shop_units[route.slot] == PlayerState.NO_CARD
	)
	_start()
	for slot: int in [0, 1]:
		_put(me, SCOUT, slot).bought_copies = 1
	me.shop_units.assign([RUNNER, SCOUT, RAIDER])
	assert_true(_cast(TOLL, 1))
	assert_true(me.hand.size() == 2 and me.hand[0].golden and me.hand[0].bought_copies == 2)
	assert_true(me.hand[1].def.id == UnitLibrary.TRIPLE_REWARD_ID)
	_start()
	me.shop_units.assign([RAIDER, &"master-at-arms", STUMP])
	var recruit := _put(me, SCOUT, 0)
	assert_true(_cast(TOLL, 1) and me.recruit_choices.size() == 1)
	assert_true(game.act(0, {"type": "recruit_target", "target": recruit.uid}) == "")
	assert_true(recruit.has_mechanic(&"badger_fury"))


## Seed pays for Root, then Molt, then the reservist. Six Health on each of
## four neighbours, even beside a Dirge-singer and through a fourth death.
func test_logs_respect_ghosts_and_expire() -> void:
	_start()
	var wall := _put(rival, RUNNER, 0)
	wall.stats.set_attack = 100
	wall.stats.set_health = 1000
	var neighbours: Array[Unit] = [
		_put(me, SCOUT, 0), _put(me, RUNNER, 2), _put(me, &"the-old-hedge", 4), _put(me, DIRGE, 5)
	]
	for ally: Unit in neighbours:
		ally.stats.set_attack = 0
	var far := _put(me, &"horde-runner", 6)
	far.stats.set_attack = 0
	_put(me, RAIDER, 1)
	_put(me, RUNNER, -1)
	me.slots[1].keywords.assign([&"pigeon_guard_post", &"taunt"])
	assert_true(_cast(LOG, 1) and _buy(LOG) and _miss(1) and _miss(-1) and _miss(7))
	assert_true(_play(3) == "" and _cast(Trial.Market.FirstSpells.FALLOW, 3))
	var singer := _put(me, &"famine-caller", -1)
	assert_true(
		game.act(0, {"type": "play", "hand": me.hand.find(singer), "slot": 6, "swap": true}) == ""
	)
	singer.stats.set_attack = 0
	assert_true(_cast(CHORUS, singer.uid))
	game.end_turn(0)
	var saved: Dictionary = RecordState.fight_players(game)[0]
	var ghost := game.player(2 if rival.id != 2 else 3)
	var parsed: Dictionary = JSON.parse_string(GhostJson.encode(saved))
	FightSnapshot.restore_player(parsed, ghost, game, GhostRun.UID_STRIDE)
	assert_true(ghost.board[1].uid == me.board[1].uid + GhostRun.UID_STRIDE)
	var before := ghost.view()
	var copy := _fight(ghost, false)
	assert_true(ghost.view() == before)
	assert_true(_triggers(copy, Spells.NURSE).size() == 3)
	assert_true(_triggers(copy, Spells.CHORUS_MARK) == [6])
	var buffs := 0
	for event: Dictionary in copy.events:
		if event.type == "buff" and event.side == 0 and event.slot in [0, 2, 4, 5]:
			assert_false(CoreUtil.to_bool(event.permanent))
			buffs += 1
	assert_true(buffs == 12)
	var fight: Dictionary
	for record: Dictionary in game.finish_round():
		if 0 in record.players:
			fight = record
	var deaths := 0
	for event: Dictionary in fight.events:
		if event.type == "death" and fight.players[event.side] == 0 and event.slot == 1:
			deaths += 1
	assert_true(deaths >= 4 and singer.stats.perm_health == 0)
	game.start_round()
	for ally: Unit in neighbours:
		assert_true(ally.stats.perm_health == 6)
	assert_true(me.slots[3].renown == 5 and me.slots[3].keywords.is_empty())
	assert_true(me.slots[1].keywords == [&"pigeon_guard_post", &"taunt"])
	assert_true(not me.has_standing(Spells.NURSE))
	for slot: int in game.geometry.back:
		assert_true(Spells.CHORUS_MARK not in me.slots[slot].keywords)
	assert_has(Spells.targets(me, CHORUS, game.geometry), singer.uid)


## An enemy's opening sweep kills two neighbours together. Neither can be
## saved by the other's log, but the living neighbour behind them gains twice.
func test_simultaneous_deaths_only_help_surviving_neighbours() -> void:
	_start()
	var left := _put(me, ADDER, 0)
	var centre := _put(me, RUNNER, 4)
	var right := _put(me, ADDER, 1)
	assert_true(_cast(LOG, 0) and _cast(LOG, 1))
	var enemy := _put(rival, STRIPPER, 4)
	enemy.stats.set_attack = 0
	centre.stats.set_attack = 0
	rival.hand.append(game.new_unit(game.library.get_card(CHORUS), false))
	assert_true(game.act(rival.id, {"type": "play", "hand": 0, "target": enemy.uid}) == "")
	var combat := _fight(me)
	assert_true(left.stats.perm_health == 0 and right.stats.perm_health == 0)
	assert_true(_triggers(combat, Spells.NURSE).size() == 2 and centre.stats.perm_health == 4)


## The Ballista brings in an enemy reservist on Renown. Checking that
## Renown during the Log's buff must not change who collects Hazard Pay.
func test_nursing_a_neighbour_keeps_hazard_pay_on_the_right_side() -> void:
	var pay := Trial.Market.HazardPay.ID
	for first: bool in [true, false]:
		_start()
		var bee := _put(me, &"bumblebee", 0)
		var launcher := _put(me, &"toothpick-ballista", 4)
		_put(rival, ADDER, 0)
		rival.slots[0].renown = 5
		_put(rival, RUNNER, -1)
		if first:
			assert_true(_cast(LOG, 0))
		assert_true(_cast(pay, bee.uid))
		if not first:
			assert_true(_cast(LOG, 0))
		var copy := _fight(me, false)
		var live := _fight(me)
		assert_eq(launcher.stats.perm_health, Spells.HEALTH)
		assert_eq(me.gold_next_turn, Trial.Market.HazardPay.PAYOUT)
		assert_has(_launcher_sources(live), "Nurse Log +0/+2 permanently.")
		assert_has(_launcher_sources(copy), "Nurse Log +0/+2 this fight.")


func _launcher_sources(combat: Combat) -> Array:
	var replay := FightReplay.build({}, combat.events, ViewAdapter.catalog(content))
	for step: Dictionary in replay.steps:
		var card := CoreUtil.to_dict(step.state.boards[0][4])
		for line: String in card.get("sources", []):
			if "+0/+2" in line:
				return card.sources
	return []


func test_nurse_log_counts_from_the_health_left_after_losing_a_lender() -> void:
	_start()
	_put(me, RUNNER, 0)
	_put(me, &"sett-shield-bearer", 4)
	_put(rival, &"toothpick-ballista", 0)
	assert_true(_cast(LOG, 4))
	var combat := _fight(me)
	var replay := FightReplay.build({}, combat.events, ViewAdapter.catalog(content))
	FightScreen.schedule(replay)
	var counted: Array = []
	for gain: Dictionary in replay.plan.gains:
		if "health" in gain.stats:
			counted.append(gain.stats.health)
	assert_has(counted, [7, 9, 2])


func test_chorus_can_mark_the_front_and_leave_the_back_silent() -> void:
	_start()
	var first := _put(me, RAIDER, 0)
	var second := _put(me, &"famine-caller", 3)
	var back := _put(me, STRIPPER, 5)
	_put(rival, WARDEN, 0)
	assert_eq(Spells.targets(me, CHORUS, game.geometry), [first.uid, second.uid, back.uid])
	assert_true(_cast(CHORUS, second.uid))
	assert_true(Spells.targets(me, CHORUS, game.geometry).is_empty())
	for slot: int in game.geometry.front:
		assert_has(me.slots[slot].keywords, Spells.CHORUS_MARK)
	for slot: int in game.geometry.back:
		assert_does_not_have(me.slots[slot].keywords, Spells.CHORUS_MARK)
	assert_eq(_triggers(_fight(me), Spells.CHORUS_MARK), [0, 3])


func test_chorus_moves_with_the_row() -> void:
	_start()
	var front := _put(me, STRIPPER, 0)
	var seed_unit := _put(me, RAIDER, 4)
	var toad := _put(me, TOAD, 5)
	var dirge := _put(me, DIRGE, 6)
	var victim := _put(rival, RUNNER, 0)
	assert_true(_buy(CHORUS))
	assert_true(_miss(toad.uid) and _miss(dirge.uid))
	assert_true(_play(seed_unit.uid) == "" and _buy(CHORUS) and _miss(seed_unit.uid))
	assert_true(_miss(front.uid))
	assert_true(game.act(0, {"type": "move", "from": 4, "to": 0}) == "")
	assert_true(Spells.singers(me, game.geometry.back) == [front.uid])
	var combat := _fight(me)
	assert_true(_triggers(combat, Spells.CHORUS_MARK) == [4])
	assert_true(_triggers(combat, &"locust_death_damage_all") == [4, 4])
	assert_true(_triggers(combat, &"destroy_killer").is_empty())
	assert_eq(CoreUtil.to_int(combat.result.attacks), 0)
	assert_eq(CoreUtil.to_array(combat.result.deaths), [0, 1])
	assert_eq(CoreUtil.to_int(combat.result.winner), 0)
	assert_eq(victim.health(), 7)
	assert_true(game.act(0, {"type": "to_hand", "slot": 4}) == "")
	assert_true(Spells.singers(me, game.geometry.back).is_empty())


## Keep the spell and the board, reverse the singers. Only Seed first gives
## Old Stump a recruit to summon while everybody is alive.
func test_seed_before_stump_changes_the_opening() -> void:
	_start()
	var seed_unit := _put(me, RAIDER, 4)
	var stump := _put(me, STUMP, 5)
	var gleaner := _put(me, &"gleaner", 0)
	for unit: Unit in [seed_unit, stump, gleaner, _put(rival, RUNNER, 0)]:
		unit.stats.set_attack = 0
	assert_true(_cast(LOG, 4) and _cast(CHORUS, stump.uid))
	for forward: bool in [true, false]:
		if not forward:
			assert_true(game.act(0, {"type": "move", "from": 4, "to": 5}) == "")
		var fight := _fight(me, false)
		var opening: Array[String] = []
		for event: Dictionary in fight.events:
			if event.type == "attack":
				break
			if event.type == "trigger":
				opening.append(str(event.mechanic))
			assert_ne(str(event.type), "death")
		assert_true("thorn_seed" in opening and ("thorn_old_stump" in opening) == forward)
		assert_true("locust_glean" not in opening and Spells.NURSE not in opening)
		assert_true(opening.count(String(Spells.CHORUS_MARK)) == 2)


## When Ballista opens first, the fallen Raider still supplies Seed. Its
## Molt arrives in time to fight but too late to sing. Reverse the opening
## order and the Stripper clears Ballista before it can kill the Raider.
func test_a_singer_can_be_silenced_before_its_opening() -> void:
	_start()
	var raider := _put(me, RAIDER, 4)
	_put(me, STRIPPER, 5)
	_put(rival, &"toothpick-ballista", 0)
	assert_true(_cast(CHORUS, raider.uid))
	var orders: Array[int] = []
	for fight_seed: int in range(1, 17):
		var combat := _fight(me, false, fight_seed)
		var deaths := CoreUtil.to_int(combat.result.deaths[0])
		assert_true(_triggers(combat, &"thorn_seed") == [4])
		assert_true(_triggers(combat, Spells.CHORUS_MARK) == ([5] if deaths else [4, 5]))
		if not orders.has(deaths):
			orders.append(deaths)
		if orders.size() == 2:
			return
	fail_test("The Ballista never silenced a singer.")


## From a fresh shop and no edits to the player, reach the higher tiers and
## buy all three spells. Rebuild the next turn from inputs alone.
func test_replay_all_three_casts_from_ordinary_offers() -> void:
	var flow := _flow(72)
	var player := flow.human()
	var remaining := Spells.IDS.duplicate()
	for turn: int in range(1, 14):
		flow.start_round()
		if player.board[4] == null:
			for i: int in player.shop_units.size():
				if (
					player.shop_units[i]
					in [SCOUT, RAIDER, &"green-recruit", STRIPPER, &"famine-caller"]
				):
					assert_true(flow.act({"type": "buy", "index": i, "slot": 4}) == "")
					break
		while player.tier < 5 and player.gold >= flow.session.rules.upgrade_cost(player):
			assert_true(flow.act({"type": "upgrade"}) == "")
		if player.tier == 5 and player.board[4] != null:
			for roll: int in 8:
				for i: int in player.shop_spells.size():
					var id := player.shop_spells[i]
					if id not in remaining or player.gold < flow.session.library.get_card(id).cost:
						continue
					var choices := Spells.targets(player, id, flow.session.geometry)
					if choices.is_empty():
						continue
					var aim := 4 if id == LOG else choices[0]
					var hand := player.hand.size()
					assert_true(flow.act({"type": "buy", "spell": true, "index": i}) == "")
					assert_true(flow.act({"type": "play", "hand": hand, "target": aim}) == "")
					if not player.recruit_choices.is_empty():
						assert_true(
							(
								flow.act({"type": "recruit_target", "target": player.board[4].uid})
								== ""
							)
						)
					remaining.erase(id)
				if remaining.is_empty() or player.gold <= 5 or roll == 7:
					break
				assert_true(flow.act({"type": "refresh"}) == "")
		flow.finish_round()
		if remaining.is_empty():
			flow.start_round()
			var retry := _flow(72)
			assert_true(retry.repeat_before(flow.turns, turn + 1) == "")
			retry.start_round()
			assert_eq(retry.turns, flow.turns)
			assert_eq(retry.human().view(), player.view())
			return
	fail_test("Could not cast all three spells before the last shop.")
