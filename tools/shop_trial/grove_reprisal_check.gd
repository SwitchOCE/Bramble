extends "res://tools/shop_trial/shift_motion_check.gd"
## Real combat on the fight screen. Run at --fixed-fps 60, 30 or 15.


func _run() -> void:
	Sound.table = {}
	var game := GameController.new()
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(game)
	game.fight = _screen
	game.add_child(_screen)
	game.add_child(_motion)
	_motion.setup(game)
	game.add_child(_flight)
	_flight.setup(game)
	for side: int in 2:
		await _warden(side)
	await _controls()
	# The Hedge lets the Toad come back with a fresh UID and kill a second Brock.
	_raider(false)
	await _through(1)
	var shots := _motion._reprisal.strikes
	assert(shots.size() == 2 and shots[0].slot == shots[1].slot)
	assert(shots[0].source != shots[1].source and shots[0].killer != shots[1].killer)
	for shot: Motion.Reprisal.Strike in shots:
		await _through(shot.land)
		assert(_motion._reprisal._live == [shot] and _motion._reprisal.is_visible_in_tree())
	_screen.skip()
	assert(_motion._reprisal.strikes.is_empty())
	print("PASS: Toad, both directions, timing, pause, speed, H, replay, skip, Root and controls")
	get_tree().quit()


## One quiet spectator on side zero fixes who attacks. The Toad can die
## attacking the Warden or defending against it.
func _duel(side: int, id: StringName, trade := false) -> FightReplay:
	var game := _content.new_session(1)
	Trial.install(game, Trial.SHIFT)
	game.start_round()
	var opponent := &"harvest-piper" if trade else &"gate-warden"
	var warden := game.new_unit(game.library.get_card(opponent), false)
	warden.stats.set_attack = 31
	warden.stats.set_health = 4 if trade else 95
	game.player(1 - side).place(warden, 1)
	game.player(side).place(game.new_unit(game.library.get_card(id), false), 0)
	game.player(0).place(game.new_unit(game.library.get_card(&"thimble-sentinel"), false), 6)
	var fight := Combat.create(game.geometry, game.config, game.registry, game.library, 1)
	var a := game.player(0)
	var b := game.player(1)
	fight.run([a.board, b.board], [0, 1], [a, b], [true, false])
	var catalog := {}
	ViewAdapter.add_fight_cards(_content, fight.events, catalog)
	var replay := FightReplay.build({"you_side": 0}, fight.events, catalog)
	_screen.play(replay)
	return replay


func _warden(side: int) -> void:
	_screen.speed = 1.0 if side == 0 else 2.0
	var replay := _duel(side, &"bitter-toad")
	var plan := replay.plan
	var before := [plan._events, plan._reveal, plan.bursts, plan.cues, plan.result_frame]
	before = before.duplicate(true)
	await _through(1)
	var effect := _motion._reprisal
	assert(effect.strikes.size() == 1 and not effect.visible)
	var shot := effect.strikes[0]
	assert(shot.ours == (side == 0) and shot.slot == _screen.unit_xy(side, 0))
	assert(shot.source == (plan.attacks[0].attacker if side == 0 else plan.attacks[0].target))
	assert(shot.killer == (plan.attacks[0].target if side == 0 else plan.attacks[0].attacker))
	var destroy := plan._events.find_custom(func(e: Dictionary) -> bool: return e.type == "destroy")
	assert(destroy > 0 and shot.land == plan._reveal[destroy])
	assert(shot.start == plan.single_deaths[shot.source] and shot.land > shot.start)
	await _through(shot.start + 1)
	assert(effect.is_visible_in_tree() and effect._live == [shot])
	assert(effect._card(shot.source) != null and _screen._kept_node(shot.source) == null)
	assert(effect._card(shot.killer).position == _screen.unit_xy(1 - side, 1))
	await _through(shot.land - 8)
	assert(_screen._clock < shot.land and not _screen._front.has_node(shot.splash))
	for burst: Dictionary in _screen._bursts_on:
		var number: Control = burst.node
		assert(number.visible)
	await _through(shot.land)
	var blank := _screen._front.get_node(shot.splash) as Control
	assert(not blank.visible and effect.is_visible_in_tree())
	_screen.set_process(false)
	var stopped := _screen._clock
	await get_tree().process_frame
	await get_tree().process_frame
	assert(stopped == _screen._clock and stopped == effect._clock)
	_motion.enabled = false
	assert(blank.visible and not effect.is_visible_in_tree())
	_motion.enabled = true
	assert(not blank.visible and effect.is_visible_in_tree())
	_screen.set_process(true)
	await _through(CoreUtil.to_int(plan.single_deaths[shot.killer]) + 1)
	assert(_screen._kept_node(shot.killer) == null and effect._card(shot.killer) != null)
	await _through(shot.land + Motion.Reprisal.CRACK)
	assert(not effect.visible and not blank.visible)
	_screen.skip()
	assert(effect.strikes.is_empty() and not effect.is_visible_in_tree())
	_screen.speed = 0.5
	_screen.play(replay)
	await _through(shot.land - 4)
	assert(effect.is_visible_in_tree() and effect.strikes[0].land == shot.land)
	_screen.skip()
	assert(effect.strikes.is_empty() and not effect.is_visible_in_tree())
	assert(before == [plan._events, plan._reveal, plan.bursts, plan.cues, plan.result_frame])


func _controls() -> void:
	_screen.speed = 2.0
	for id: StringName in [&"bitter-toad", &"bumblebee", &"heath-adder"]:
		var plan := _duel(0, id, id == &"bitter-toad").plan
		await _through(1)
		var destroy := plan._events.any(func(e: Dictionary) -> bool: return e.type == "destroy")
		assert(destroy == (id == &"heath-adder"))
		if id == &"bitter-toad":
			assert(plan.falls.size() == 2)
		if id == &"bumblebee":
			var sting := func(e: Dictionary) -> bool: return e.get("mechanic") == "sting_killer"
			assert(plan._events.any(sting))
		assert(_motion._reprisal.strikes.is_empty())
		for hit: Dictionary in plan.bursts:
			await _through(CoreUtil.to_int(hit.frame))
			assert(not _motion._reprisal.is_visible_in_tree())
			for burst: Dictionary in _screen._bursts_on:
				var splash: Control = burst.node
				assert(splash.visible)
		_screen.skip()
