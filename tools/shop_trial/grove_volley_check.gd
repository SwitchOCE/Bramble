extends "res://tools/shop_trial/shift_motion_check.gd"
## Real Crab-apple, Pip and Plague fights on the practice table. Fixed 30 fps.


func _run() -> void:
	Sound.table = {}
	var game := GameController.new()
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(game)
	game.fight = _screen
	game.add_child(_screen)
	FightTable.new().install(_screen)
	game.add_child(_motion)
	_motion.setup(game)
	game.add_child(_flight)
	_flight.setup(game)
	for side: int in 2:
		await _apple(side)
	await _pair()
	await _blocked()
	print("PASS Plague: Pip, both sides, simultaneous, blocked, pause, H, speed, replay and skip")
	get_tree().quit()


func _battle(side: int, pair := false, immune := false) -> FightReplay:
	var game := _content.new_session(3)
	Trial.install(game, Trial.SHIFT)
	game.start_round()
	var us := game.player(side)
	# A quiet first death lets both Plagues share one beat.
	var lead := &"harvest-piper" if pair else &"crab-apple"
	us.place(game.new_unit(game.library.get_card(lead), false), 3)
	var locust := game.library.get_card(&"the-eighth-plague")
	us.place(game.new_unit(locust, false), 5)
	if pair:
		us.place(game.new_unit(locust, true), 6)
	var id := &"stag-beetle" if immune else &"harvest-piper"
	var wall := game.new_unit(game.library.get_card(id), false)
	wall.stats.set_attack = 100
	wall.stats.set_health = 500
	game.player(1 - side).place(wall, 2)
	var battle := Combat.create(game.geometry, game.config, game.registry, game.library, 2)
	var a := game.player(0)
	var b := game.player(1)
	battle.run([a.board, b.board], [0, 1], [a, b], [true, false])
	var catalog := {}
	ViewAdapter.add_fight_cards(_content, battle.events, catalog)
	var replay := FightReplay.build({"you_side": 0}, battle.events, catalog)
	_screen.play(replay)
	return replay


func _apple(side: int) -> void:
	_screen.speed = 1.0
	var replay := _battle(side)
	var plan := replay.plan
	var before := _snapshot(plan)
	await _through(1)
	var volley := _motion._volley
	assert(volley.shots.size() == 2 and not volley.visible)
	var apple := volley.shots[0]
	var pip := volley.shots[1]
	assert(apple.wings == 1 and pip.wings == 2 and apple.source == pip.source)
	var token := -1
	for i: int in plan._events.size():
		var event: Dictionary = plan._events[i]
		if event.type == "summon" and event.id == "pip":
			token = event.uid
		if event.type == "death" and event.uid == token:
			assert(pip.start == plan._reveal[i] and pip.start < pip.launch)
		if event.type == "damage" and not event.from_attack:
			var shot := apple if event.amount == 1 else pip
			assert(shot.land == plan._reveal[i] and shot.target == "u%d" % event.uid)
			assert(shot.source == "u%d" % event.source_uid)
	assert(token >= 0)
	await _through(apple.launch + 2)
	assert(volley._live == [apple] and volley.is_visible_in_tree())
	assert(_screen._clock < apple.land and _screen._kept_node(apple.source) != null)
	var stopped := _screen._clock
	get_tree().paused = true
	await get_tree().process_frame
	await get_tree().process_frame
	assert(volley._clock == stopped and _screen._clock == stopped)
	_motion.enabled = false
	assert(not volley.is_visible_in_tree())
	_motion.enabled = true
	assert(volley.is_visible_in_tree() and volley._clock == stopped)
	get_tree().paused = false
	await _through(apple.land)
	assert(volley._live == [apple] and volley._clock == _screen._clock)
	assert(_screen._bursts_on.any(func(b: Dictionary) -> bool: return b.key == apple.target))
	await _through(apple.land + Motion.Volley.SCATTER)
	assert(not volley.visible)
	await _through(pip.launch + 2)
	assert(volley._live == [pip] and _screen._clock < pip.land)
	_screen.skip()
	assert(volley.shots.is_empty() and not volley.is_visible_in_tree())
	_screen.speed = 2.0
	_screen.play(replay)
	await _through(pip.land)
	assert(volley.is_visible_in_tree() and volley.shots[1].land == pip.land)
	_screen.skip()
	assert(before == _snapshot(plan))
	_missing_timing(plan)


static func _snapshot(plan: FightTimeline) -> Array:
	var data := [
		plan._events, plan._reveal, plan.segments, plan.bursts, plan.cues, plan.result_frame
	]
	return data.duplicate(true)


func _missing_timing(plan: FightTimeline) -> void:
	var sample := FightTimeline.new()
	sample._events = plan._events
	sample._reveal = plan._reveal
	var volley := Motion.Volley.new()
	sample.bursts = plan.bursts
	volley.read(_screen, sample)
	assert(volley.shots.is_empty())
	sample.segments = plan.segments
	sample.bursts = []
	volley.read(_screen, sample)
	assert(volley.shots.is_empty())
	volley.free()


func _pair() -> void:
	_screen.speed = 0.5
	_battle(0, true)
	await _through(1)
	var volley := _motion._volley
	var first := volley.shots[0]
	var second := volley.shots[1]
	assert(first.land == second.land and first.source != second.source)
	assert(first.target == second.target and first.wings == 1 and second.wings == 2)
	await _through(first.launch + 4)
	assert(volley._live == [first, second])
	await _through(first.land)
	assert(volley._live == [first, second])
	_screen.skip()


func _blocked() -> void:
	var plan := _battle(1, false, true).plan
	await _through(1)
	assert(plan._events.any(func(e: Dictionary) -> bool: return e.type == "prevented"))
	assert(_motion._volley.shots.is_empty() and not _motion._volley.visible)
	_screen.skip()
