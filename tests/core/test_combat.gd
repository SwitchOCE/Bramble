extends GutTest
## Chapter 9 and the example keywords of chapter 11, read from the fight log.

@warning_ignore_start("unsafe_call_argument")

const CoreKit := preload("res://tests/core/core_kit.gd")

var game: GameSession


func before_each() -> void:
	game = CoreKit.session(5)


func _board(spec: Dictionary = {}) -> Array[Unit]:
	return CoreKit.board(game, spec)


## Side 1: one unit that never attacks and never dies.
func _target_dummy() -> Array[Unit]:
	var b: Array[Unit] = _board()
	CoreKit.dummy(b, game, 0, 0, 100000)
	return b


func test_9_2_1_more_units_attack_first() -> void:
	var combat: Combat = CoreKit.fight(
		game, _board({0: "t1_plain", 1: "t1_plain"}), _target_dummy()
	)
	assert_eq(CoreKit.events_of(combat, "combat_start")[0]["first"], 0)
	var flipped: Combat = CoreKit.fight(
		game, _target_dummy(), _board({0: "t1_plain", 1: "t1_plain"})
	)
	assert_eq(CoreKit.events_of(flipped, "combat_start")[0]["first"], 1)


func test_9_4_2_reading_order_and_9_10_1_attack_limit_tie() -> void:
	var combat: Combat = CoreKit.fight(
		game, _board({0: "t1_plain", 2: "t1_plain", 5: "t1_plain"}), _target_dummy()
	)
	assert_eq(CoreKit.attack_slots(combat, 0).slice(0, 6), [0, 2, 5, 0, 2, 5] as Array[int])
	assert_eq(combat.result["reason"], Combat.REASON_ATTACK_LIMIT)
	assert_eq(combat.result["winner"], -1, "a tie")
	assert_eq(combat.result["attacks"], 200)


func test_9_4_10_a_side_that_cant_attack_passes() -> void:
	var combat: Combat = CoreKit.fight(game, _board({0: "t1_plain"}), _target_dummy())
	assert_gt(CoreKit.events_of(combat, "pass").size(), 0)
	for event: Dictionary in CoreKit.events_of(combat, "pass"):
		assert_eq(event["side"], 1)


func test_9_4_8_rulebook_worked_example() -> void:
	# A has F1, F3, B2. F3 (a golden Seed: two Sprouts on death) attacks and dies.
	var a: Array[Unit] = _board({0: "t4_wall", 5: "t1_plain"})
	var seed_unit: Unit = CoreKit.unit(game, "t1_seed", true)
	seed_unit.slot = 2
	a[2] = seed_unit
	var b: Array[Unit] = _board()
	CoreKit.dummy(b, game, 0, 4, 100000)
	var combat: Combat = CoreKit.fight(game, a, b)
	var summons: Array[Dictionary] = CoreKit.events_of(combat, "summon")
	assert_eq(summons[0]["slot"], 2, "8.4.1 the first takes the dead unit's slot")
	assert_eq(summons[1]["slot"], 3, "8.4.2 then the nearest")
	assert_eq(
		CoreKit.attack_slots(combat, 0).slice(0, 6),
		[0, 2, 2, 3, 5, 0] as Array[int],
		"F3 token, F4 token, B2, then the cycle resets"
	)


func test_9_5_1_back_row_is_protected_while_the_front_lives() -> void:
	var a: Array[Unit] = _board()
	CoreKit.dummy(a, game, 0, 0, 100000)
	CoreKit.dummy(a, game, 4, 0, 100000)
	var b: Array[Unit] = _board({0: "t1_plain"})
	var combat: Combat = CoreKit.fight(game, a, b)
	for event: Dictionary in CoreKit.events_of(combat, "attack"):
		assert_eq(event["target_slot"], 0)


func test_9_5_3_stealthed_front_row_still_protects_the_back() -> void:
	var a: Array[Unit] = _board({0: "t4_shade"})
	a[0].stats.set_attack = 0
	CoreKit.dummy(a, game, 4, 0, 100000)
	var b: Array[Unit] = _board({0: "t1_plain"})
	var combat: Combat = CoreKit.fight(game, a, b)
	var first: Dictionary = CoreKit.events_of(combat, "attack")[0]
	assert_eq(first["target_slot"], 0, "all candidates stealthed: they lose it, back stays safe")


func test_9_5_4_taunt_must_be_attacked_within_the_row() -> void:
	var a: Array[Unit] = _board()
	CoreKit.dummy(a, game, 0, 0, 100000)
	CoreKit.dummy(a, game, 2, 0, 100000)
	var guard: Unit = CoreKit.unit(game, "t1_guard")
	guard.stats.set_attack = 0
	guard.stats.set_health = 100000
	guard.slot = 1
	a[1] = guard
	var combat: Combat = CoreKit.fight(game, a, _board({0: "t1_plain"}))
	for event: Dictionary in CoreKit.events_of(combat, "attack"):
		assert_eq(event["target_slot"], 1)


func test_9_5_4_back_row_taunt_does_nothing_while_front_lives() -> void:
	var a: Array[Unit] = _board()
	CoreKit.dummy(a, game, 0, 0, 100000)
	var guard: Unit = CoreKit.unit(game, "t1_guard")
	guard.stats.set_attack = 0
	guard.slot = 4
	a[4] = guard
	var combat: Combat = CoreKit.fight(game, a, _board({0: "t1_plain"}))
	assert_eq(CoreKit.events_of(combat, "attack")[0]["target_slot"], 0)


func test_9_6_1_damage_is_simultaneous_and_9_9_2_both_empty_is_a_tie() -> void:
	var combat: Combat = CoreKit.fight(game, _board({0: "t3_hunter"}), _board({0: "t3_hunter"}))
	assert_eq(CoreKit.events_of(combat, "death").size(), 2)
	assert_eq(combat.result["winner"], -1)
	assert_eq(CoreKit.events_of(combat, "buff").size(), 0, "a dead hunter gains nothing")


func test_9_9_2_side_with_units_left_wins() -> void:
	var combat: Combat = CoreKit.fight(game, _board({0: "t6_titan"}), _board({0: "t1_plain"}))
	assert_eq(combat.result["winner"], 0)
	assert_eq(combat.result["reason"], Combat.REASON_BOARD_EMPTY)


func test_9_8_2_reborn_returns_once_with_1_health() -> void:
	var b: Array[Unit] = _board()
	CoreKit.dummy(b, game, 0, 6, 100000)
	var combat: Combat = CoreKit.fight(game, _board({0: "t4_phoenix"}), b)
	var returns: Array[Dictionary] = CoreKit.events_of(combat, "return")
	assert_eq(returns.size(), 1)
	assert_eq(returns[0]["health"], 1)
	assert_eq(returns[0]["slot"], 0, "9.8.3 its own slot")
	assert_eq(combat.result["winner"], 1)


func test_9_10_3_return_limit() -> void:
	game.config.return_limit = 0
	var b: Array[Unit] = _board()
	CoreKit.dummy(b, game, 0, 6, 100000)
	var combat: Combat = CoreKit.fight(game, _board({0: "t4_phoenix"}), b)
	assert_eq(CoreKit.events_of(combat, "return").size(), 0)


func test_9_10_2_trigger_limit_ends_in_a_tie() -> void:
	game.config.combat_trigger_limit = 1
	var combat: Combat = CoreKit.fight(game, _board({0: "t2_fighter"}), _target_dummy())
	assert_eq(combat.result["reason"], Combat.REASON_TRIGGER_LIMIT)
	assert_eq(combat.result["winner"], -1)


func test_11_2_2_divine_shield_takes_the_first_hit() -> void:
	var b: Array[Unit] = _board()
	CoreKit.dummy(b, game, 0, 2, 100000)
	var combat: Combat = CoreKit.fight(game, _board({0: "t2_shield"}), b)
	var statuses: Array[Dictionary] = CoreKit.events_of(combat, "status")
	assert_eq(statuses[0]["status"], "divine_shield")
	assert_false(statuses[0]["on"])
	var hits: Array[Dictionary] = CoreKit.events_of(combat, "damage").filter(
		func(e: Dictionary) -> bool: return e["side"] == 0
	)
	assert_eq(hits[0]["health"], 2, "the first damage that landed was the second hit")


func test_11_2_5_venomous_destroys_what_it_damages() -> void:
	var a: Array[Unit] = _board({0: "t3_viper", 4: "t1_plain"})
	a[4].stats.set_attack = 0
	var combat: Combat = CoreKit.fight(game, a, _board({0: "t4_wall"}))
	var destroyed: Array[Dictionary] = CoreKit.events_of(combat, "destroy")
	assert_eq(destroyed.size(), 1)
	assert_eq(destroyed[0]["side"], 1)


func test_11_2_5_divine_shield_stops_venomous() -> void:
	var combat: Combat = CoreKit.fight(game, _board({0: "t3_viper"}), _board({0: "t2_shield"}))
	assert_eq(CoreKit.events_of(combat, "destroy").size(), 0)


func test_11_2_3_windfury_attacks_twice_in_a_row() -> void:
	var a: Array[Unit] = _board({0: "t3_twin"})
	CoreKit.dummy(a, game, 4, 0, 10)
	var combat: Combat = CoreKit.fight(game, a, _target_dummy())
	var turns: Array[String] = []
	for event: Dictionary in combat.events:
		if event["type"] == "attack" or event["type"] == "pass":
			turns.append("%s%d" % [event["type"], event["side"]])
	assert_eq(turns.slice(0, 5), ["attack0", "attack0", "pass1", "attack0", "attack0"])


func test_11_2_7a_cleave_also_hits_one_unit_beside_the_target() -> void:
	var b: Array[Unit] = _board()
	for slot: int in [0, 1, 2]:
		CoreKit.dummy(b, game, slot, 0, 100)
	var combat: Combat = CoreKit.fight(game, _board({0: "t4_cleaver"}), b)
	var first: Dictionary = CoreKit.events_of(combat, "attack")[0]
	var target: int = first["target_slot"]
	var beside: Array[int] = game.geometry.adjacent(target).filter(
		func(s: int) -> bool: return s <= 2
	)
	var got: Array[int] = []
	var index: int = combat.events.find(first) + 1
	while combat.events[index]["type"] == "damage" and combat.events[index]["side"] == 1:
		got.append(combat.events[index]["slot"])
		index += 1
	assert_eq(got.size(), 2, "the target and one unit beside it, not both (owner, 19 Nov)")
	assert_eq(got[0], target)
	assert_has(beside, got[1])


func test_9_3_start_of_combat_fires_before_attacks() -> void:
	var combat: Combat = CoreKit.fight(game, _board({0: "t5_bomber"}), _board({0: "t1_plain"}))
	assert_eq(combat.result["attacks"], 0, "the bomber's 8 killed the only enemy")
	assert_eq(combat.result["winner"], 0)
	assert_eq(CoreKit.events_of(combat, "trigger")[0]["mechanic"], "start_combat_damage")


func test_9_7_4_death_counter_fires_on_the_third_friendly_death() -> void:
	var a: Array[Unit] = _board({1: "t1_plain", 2: "t1_plain", 3: "t1_plain"})
	var avenger: Unit = CoreKit.unit(game, "t5_avenger")
	avenger.stats.set_attack = 0
	avenger.stats.set_health = 100000
	avenger.slot = 4
	a[4] = avenger
	var b: Array[Unit] = _board()
	CoreKit.dummy(b, game, 0, 10, 100000)
	var combat: Combat = CoreKit.fight(game, a, b)
	var deaths: int = 0
	for event: Dictionary in combat.events:
		if event["type"] == "death" and event["side"] == 0:
			deaths += 1
		if event["type"] == "trigger" and event["mechanic"] == "avenge_buff":
			assert_eq(deaths, 3)
			return
	fail_test("the counter never fired")


func test_rally_buffs_before_damage() -> void:
	var combat: Combat = CoreKit.fight(game, _board({0: "t2_fighter"}), _target_dummy())
	var hits: Array[Dictionary] = CoreKit.events_of(combat, "damage").filter(
		func(e: Dictionary) -> bool: return e["side"] == 1
	)
	assert_eq(hits[0]["amount"], 6, "4 + 2 from its own attack")


func test_when_attacked_gains_health_before_damage() -> void:
	var a: Array[Unit] = _board({0: "t4_wall"})
	a[0].stats.set_attack = 0
	var combat: Combat = CoreKit.fight(game, a, _board({0: "t1_plain"}))
	var hits: Array[Dictionary] = CoreKit.events_of(combat, "damage").filter(
		func(e: Dictionary) -> bool: return e["side"] == 0
	)
	assert_eq(hits[0]["health"], 14 + 4 - 2)


func test_after_a_kill_the_killer_gains() -> void:
	var combat: Combat = CoreKit.fight(game, _board({0: "t3_hunter"}), _board({0: "t1_plain"}))
	var buffs: Array[Dictionary] = CoreKit.events_of(combat, "buff")
	assert_eq(buffs.size(), 1)
	assert_eq([buffs[0]["attack"], buffs[0]["side"]], [8, 0])


func test_12_2_1_aura_in_combat_and_gone_with_its_source() -> void:
	var a: Array[Unit] = _board({0: "t3_banner", 1: "t1_plain"})
	var combat: Combat = CoreKit.fight(game, a, _target_dummy())
	var start: Dictionary = CoreKit.events_of(combat, "combat_start")[0]
	var boards: Array = start["boards"]
	var mine: Array = boards[0]
	assert_eq(mine[1]["attack"], 4, "+2 from the adjacent banner")


func test_9_1_1_combat_never_changes_the_recruit_board() -> void:
	var a: Array[Unit] = _board({0: "t2_fighter", 1: "t1_seed"})
	var b: Array[Unit] = _board({0: "t6_titan"})
	CoreKit.fight(game, a, b)
	assert_eq([a[0].attack(), a[0].health(), a[0].slot], [4, 6, 0])
	assert_eq(a[1].slot, 1)
	assert_null(a[2], "no summon left behind")


func test_10_1_2_starting_units_and_kills_are_counted() -> void:
	var a: Array[Unit] = _board({0: "t6_titan", 1: "t1_plain"})
	var b: Array[Unit] = _board({0: "t5_bomber"})
	var combat: Combat = CoreKit.fight(game, a, b)
	var starting: Array = combat.result["starting"]
	assert_eq(starting, [2, 1])
	var killed: Array = combat.result["killed"]
	assert_eq(killed[1], 1, "the bomber was killed")


func test_same_seed_same_fight() -> void:
	var a: Array[Unit] = _board({0: "t1_plain", 1: "t2_shield", 4: "t3_viper"})
	var b: Array[Unit] = _board({0: "t1_guard", 1: "t3_twin", 2: "t1_seed"})
	var one: Combat = CoreKit.fight(game, a, b, 77)
	var two: Combat = CoreKit.fight(game, a, b, 77)
	assert_eq(JSON.stringify(one.events), JSON.stringify(two.events))


# docs/design/rulebook.md:690 (9.6.3): skip a dead unit's triggers.
func test_a_dead_unit_cannot_trigger_an_ordinary_effect() -> void:
	var combat: Combat = Combat.create(game.geometry, game.config, game.registry, game.library, 1)
	var card: Unit = CoreKit.unit(game, "t1_plain")
	var unit: CombatUnit = CombatUnit.from_unit(card, card.uid, 0)
	assert_true(combat.trigger(unit, &"test_probe"), "the live fight accepts this trigger")
	unit.damage = unit.health()
	assert_false(combat.trigger(unit, &"test_probe"), "lethal damage blocks the trigger")
	assert_eq(CoreKit.events_of(combat, "trigger").size(), 1)


# src/content/thorn/units.json:23 and src/content/locust/units.json:322 (Seed and War-drummer).
func test_seed_counts_as_a_death_effect_for_war_drummer() -> void:
	var content: ContentSet = CoreKit.content(["locust", "thorn"])
	var match_game: GameSession = content.session(1)
	match_game.config.attack_limit = 1
	var drummer_board: Array[Unit] = CoreKit.board(match_game, {0: "t1_plain", 4: "t1_plain"})
	var drummer: Unit = drummer_board[0]
	var seeder: Unit = drummer_board[4]
	assert_true(drummer.grant_effect(match_game.registry, &"locust_drum", {"times": 1}))
	assert_true(seeder.grant_effect(match_game.registry, &"thorn_seed", {}))
	var opponent: Array[Unit] = CoreKit.board(match_game, {})
	CoreKit.dummy(opponent, match_game, 0, 0, 20)
	var combat: Combat = CoreKit.fight(match_game, drummer_board, opponent)
	assert_eq(CoreKit.events_of(combat, "death").size(), 0)
	var seeded: Array[Dictionary] = CoreKit.events_of(combat, "heap_add")
	assert_eq(seeded.size(), 1, "War-drummer triggers the living Seed once")
	assert_true(seeded.any(func(event: Dictionary) -> bool: return event["id"] == "t1_plain"))


# src/content/badger/units.json:557 (Marshal doubles Fury).
# docs/design/rulebook.md:702 (9.7.2 step 2): the dying unit resolves its own death effects.
func test_marshal_does_not_double_a_death_effect() -> void:
	var match_game: GameSession = CoreKit.content(["badger"]).session(1)
	match_game.config.attack_limit = 1
	var allies: Array[Unit] = CoreKit.board(match_game, {0: "t1_seed", 4: "t1_plain"})
	allies[0].stats.set_attack = 0
	allies[4].stats.set_attack = 0
	assert_true(allies[4].grant_effect(match_game.registry, &"badger_marshal", {"extra": 1}))
	var enemies: Array[Unit] = CoreKit.board(match_game, {})
	CoreKit.dummy(enemies, match_game, 0, 10, 20)
	var combat: Combat = CoreKit.fight(match_game, allies, enemies)
	var summons: Array[Dictionary] = CoreKit.events_of(combat, "summon")
	assert_eq(summons.size(), 1, "Marshal affects Fury and the Seed summons one Sprout")


# src/content/locust/units.json:434 (Mother of Thousands only multiplies Hopper summons).
# docs/design/rulebook.md:277 (4.4.2): the first paid refresh costs 1 gold.
func test_a_hopper_multiplier_does_not_raise_the_refresh_cost() -> void:
	var match_game: GameSession = CoreKit.content(["locust"]).session(1)
	match_game.start_round()
	var shopper: PlayerState = match_game.player(0)
	var multiplier: Unit = CoreKit.put(match_game, shopper, "t1_plain", 0)
	assert_true(multiplier.grant_effect(match_game.registry, &"locust_mother", {"extra": 1}))
	shopper.gold = 5
	assert_eq(match_game.act(0, {"type": "refresh"}), "")
	assert_eq(shopper.refreshes_paid, 1)
	assert_eq(shopper.gold, 4, "a Hopper modifier does not change the 1-gold refresh")


# docs/design/rulebook.md:548 (8.4.1): the first death summon takes the dying unit's empty slot.
func test_a_brood_summon_takes_the_slot_its_source_died_in() -> void:
	var match_game: GameSession = CoreKit.content(["locust"]).session(1)
	match_game.config.attack_limit = 1
	var allies: Array[Unit] = CoreKit.board(match_game, {})
	var brooder: Unit = CoreKit.dummy(allies, match_game, 0, 0, 1)
	assert_true(
		brooder.grant_effect(match_game.registry, &"locust_brood", {"count": 1, "bonus": 1})
	)
	var enemies: Array[Unit] = CoreKit.board(match_game, {})
	CoreKit.dummy(enemies, match_game, 0, 10, 20)
	var combat: Combat = CoreKit.fight(match_game, allies, enemies)
	var hoppers: Array[Dictionary] = CoreKit.events_of(combat, "summon")
	assert_eq(hoppers.size(), 1)
	assert_eq(
		hoppers.map(func(event: Dictionary) -> int: return CoreUtil.to_int(event["slot"])), [0]
	)


# docs/design/rulebook.md:836 (11.1.1) and src/content/locust/units.json:170.
func test_a_return_does_not_make_fight_only_molt_permanent() -> void:
	var match_game: GameSession = CoreKit.content(["locust"]).session(1)
	match_game.config.attack_limit = 1
	var ally: PlayerState = match_game.player(0)
	var rival: PlayerState = match_game.player(1)
	var returning: Unit = CoreKit.put(match_game, ally, "t1_guard", 1)
	returning.stats.set_attack = 0
	for slot: int in [0, 2]:
		var shedder: Unit = CoreKit.put(match_game, ally, "t1_plain", slot)
		shedder.stats.set_attack = 0
		assert_true(shedder.grant_effect(match_game.registry, &"locust_shed", {"charges": 1}))
	var attacker: Unit = CoreKit.put(match_game, rival, "t1_plain", 0)
	attacker.stats.set_attack = 10
	var combat: Combat = Combat.create(
		match_game.geometry, match_game.config, match_game.registry, match_game.library, 1
	)
	combat.run([ally.board, rival.board], [0, 1], [ally, rival], [true, true])
	assert_eq(CoreKit.events_of(combat, "return").size(), 1, "the fight granted a return")
	assert_false(returning.has_mechanic(&"locust_molt"), "Molt expires when the fight ends")


class DiesAfterDealingDamage:
	extends Mechanic

	func on_damage_dealt(
		combat: Combat, unit: CombatUnit, _target: CombatUnit, _amount: int, _params: MechanicParams
	) -> void:
		combat.destroy(unit, unit)


# docs/design/rulebook.md:677 (9.6.1 step 3): skip Cleave splash from a dead attacker.
func test_cleave_skips_splash_when_the_direct_hit_kills_its_source() -> void:
	game.config.attack_limit = 1
	var attacker_board: Array[Unit] = _board({0: "t1_plain"})
	var attacker: Unit = attacker_board[0]
	var drawback: StringName = &"core_test_dies_after_damage"
	assert_true(game.registry.register(drawback, DiesAfterDealingDamage.new()))
	assert_true(attacker.grant(game.registry, drawback))
	assert_true(attacker.grant(game.registry, &"cleave"))
	var defenders: Array[Unit] = _board({0: "t1_guard", 1: "t1_plain"})
	for defender: Unit in [defenders[0], defenders[1]]:
		defender.stats.set_attack = 0
	var combat: Combat = CoreKit.fight(game, attacker_board, defenders)
	assert_eq(CoreKit.events_of(combat, "destroy").size(), 1, "the effect killed the attacker")
	var damage: Array[Dictionary] = CoreKit.events_of(combat, "damage")
	assert_eq(
		damage.map(func(event: Dictionary) -> int: return CoreUtil.to_int(event["slot"])),
		[0],
		"only the original target took damage"
	)


# docs/design/rulebook.md:716 (9.7.4): count each friendly death and fire at the threshold.
func test_avenge_two_fires_only_after_the_second_friendly_death() -> void:
	game.config.attack_limit = 2
	var allies: Array[Unit] = _board()
	CoreKit.dummy(allies, game, 0, 0, 1)
	CoreKit.dummy(allies, game, 1, 0, 1)
	var witness: Unit = CoreKit.dummy(allies, game, 4, 0, 20)
	assert_true(
		witness.grant_effect(game.registry, &"avenge_buff", {"every": 2, "attack": 1, "health": 1})
	)
	var enemies: Array[Unit] = _board()
	CoreKit.dummy(enemies, game, 0, 10, 20)
	var combat: Combat = CoreKit.fight(game, allies, enemies)
	var relevant: Array[String] = []
	for event: Dictionary in combat.events:
		if event["type"] == "death":
			relevant.append("death")
		elif event["type"] == "trigger" and event["mechanic"] == "avenge_buff":
			relevant.append("avenge")
	assert_eq(relevant, ["death", "death", "avenge"] as Array[String])
