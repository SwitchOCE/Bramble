extends Node
## Play the actual combat log on the real screen. Run at --fixed-fps 60 or 15.

const Motion := preload("res://tools/shop_trial/shift_motion.gd")
const FightTable := preload("res://tools/shop_trial/grove_fight_table.gd")
const Flight := preload("res://tools/shop_trial/flight.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Spells := preload("res://tools/shop_trial/shift_spells.gd")

var _screen := FightScreen.new()
var _motion := Motion.new()
var _flight := Flight.new()
var _content := Trial.content_for(Trial.SHIFT)


func _ready() -> void:
	_run.call_deferred()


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

	_play(0)
	await _through(1)
	assert(_motion._arrivals.size() == 2)
	var step_in := _motion._arrivals[0]
	var molt := _motion._arrivals[1]
	assert(step_in.ours and not step_in.molt and molt.molt)
	assert(step_in.key != molt.key and step_in.at == molt.at)
	assert(step_in.at == _screen.unit_xy(0, 2) + _screen.card_box() / 2.0)
	assert(_flight._gifts.size() == 1)
	assert(_motion._awards.size() == 2)
	var gain := _motion._awards[0]
	assert(gain.amount == 3 and gain.land >= step_in.end)
	assert(gain.at.x == step_in.at.x and gain.from.size() == 1)
	assert(gain.from[0].x == _screen.unit_xy(0, 1).x + _screen.card_box().x / 2.0)
	await _through(step_in.start + 1)
	var near_start := step_in.tab.position.y
	await _through(step_in.frame + 4)
	assert(step_in.tab.position.y < near_start)
	assert(_motion._glass.visible and step_in.tab.is_visible_in_tree())
	assert(step_in.tab.modulate.a > 0.9)
	var stopped := _screen._clock
	var position_at_pause := step_in.tab.position
	get_tree().paused = true
	await get_tree().process_frame
	await get_tree().process_frame
	assert(_screen._clock == stopped and step_in.tab.position == position_at_pause)
	get_tree().paused = false
	_motion.enabled = false
	assert(not step_in.tab.is_visible_in_tree())
	_motion.enabled = true
	assert(step_in.tab.is_visible_in_tree() and step_in.tab.position == position_at_pause)
	await _through(gain.land + 1)
	assert(not step_in.tab.is_visible_in_tree())
	assert(gain.plate.is_visible_in_tree() and gain.plate.modulate.a > 0.9)
	var lunge_z := GlassPieces.as_int(GlassPieces.rule("fight", ".card.lunge", "z-index"))
	assert(not gain.plate.z_as_relative and gain.plate.z_index < lunge_z)
	await _through(molt.frame + 5)
	assert(_motion._active == [molt] and molt.tab.is_visible_in_tree())
	assert(molt.tab.position.y + molt.tab.size.y < molt.at.y)
	_screen.skip()
	assert(not _motion._glass.visible and _motion._arrivals.is_empty())
	assert(await _replacement_hits(step_in.key, molt.key, molt.frame))

	_screen.speed = 2.0
	_play(1)
	await _through(1)
	var far := _motion._arrivals[0]
	assert(_motion._awards.is_empty())
	assert(not far.ours and far.at.y < step_in.at.y)
	await _through(far.start + 1)
	var far_start := far.tab.position.y
	await _through(far.frame + 1)
	assert(far.tab.is_visible_in_tree() and _motion._active == [far])
	assert(far.tab.position.y > far_start)
	assert(not far.tab.z_as_relative and far.tab.z_index < lunge_z)
	await _through(_screen._schedule.result_frame)
	assert(not _motion._glass.visible and _motion._arrivals.is_empty())

	# A summon and a Root return share the engine's drop motion. Only Root gets the clasps.
	_screen.speed = 1.0
	_play(0, true)
	await _through(1)
	assert(_motion._arrivals.size() == 1 and _motion._arrivals[0].root)
	assert(_motion._grove._counter == null and _motion._grove.transfers.size() >= 2)
	var root := _motion._arrivals[0]
	assert(root.start < root.frame)
	await _through(root.frame + 1)
	assert(_motion._grove._counter == null and _screen.targets_of("counter").size() == 1)
	var anchored := root.tab.position
	assert(anchored.x > root.at.x + _screen.card_box().x / 2)
	assert(not root.tab.z_as_relative and root.tab.z_index < lunge_z)
	await _through(root.frame + 12)
	assert(root.tab.is_visible_in_tree() and root.tab.position == anchored)
	assert(root.tab.modulate.a > 0.7)
	_screen.skip()
	_play(1, true)
	await _through(1)
	assert(_motion._arrivals[0].root and not _motion._arrivals[0].ours)
	assert(_motion._grove.transfers.is_empty() and _motion._grove._counter == null)
	_screen.skip()
	await _toad()
	_raider(true)
	await _through(1)
	var moves := _motion._grove.transfers
	assert(moves[0].deposit and not moves[1].deposit and moves[1].slot == 0)
	assert(moves[0].land <= moves[1].start)
	assert(_motion._arrivals[0].root and _motion._arrivals[1].molt)
	_screen.skip()
	print(
		"PASS: Reserve, Molt, gift, Renown, both sides, pause, skip, toggle, speed, Seed and Root"
	)
	get_tree().quit()


func _through(frame: int) -> void:
	while _screen._clock < frame:
		await get_tree().process_frame


## The same Sentry falls twice. Its first fatal hit must clear for Molt.
## The second keeps its full hold over the empty slot, even on a replay.
func _replacement_hits(first: String, returned: String, arrival: int) -> bool:
	var replay := _screen._replay
	var before := replay.plan.bursts.duplicate(true)
	for speed: float in [1.0, 0.5]:
		_screen.speed = speed
		_screen.play(replay)
		await _through(arrival - 16)
		var hit := _damage_number(first)
		if hit == null or not hit.visible or hit.modulate.a != 1.0:
			return false
		await _through(arrival)
		if not is_zero_approx(hit.modulate.a):
			return false
		await _through(CoreUtil.to_int(replay.plan.single_deaths[returned]) + 15)
		var last := _damage_number(returned)
		if last == null or not last.visible or last.modulate.a != 1.0:
			return false
		_screen.skip()
	return replay.plan.bursts == before


func _damage_number(key: String) -> Control:
	for burst: Dictionary in _screen._bursts_on:
		if burst.key == key:
			return burst.node
	return null


func _play(you: int, other: bool = false) -> void:
	var game := _content.new_session(3)
	Trial.install(game, Trial.SHIFT)
	game.start_round()
	var us := game.player(0)
	var them := game.player(1)
	var wall := game.new_unit(game.library.get_card(&"harvest-piper"), false)
	wall.stats.set_attack = 100
	wall.stats.set_health = 1000
	them.place(wall, 0)
	if other:
		us.place(game.new_unit(game.library.get_card(&"crab-apple"), false), 1)
		us.place(game.new_unit(game.library.get_card(&"blackthorn-sapling"), false), 3)
		for i: int in 4:
			us.heap(&"thorn_compost").add(&"pip", 1)
	else:
		us.place(game.new_unit(game.library.get_card(&"colour-sergeant"), false), 1)
		us.board[1].stats.set_attack = 0
		us.place(game.new_unit(game.library.get_card(&"hedgerow-scout"), false), 2)
		us.place(game.new_unit(game.library.get_card(&"harvest-piper"), false), 5)
		var sentry := game.new_unit(game.library.get_card(&"husk-sentry"), false)
		assert(sentry.grant(game.registry, Spells.LOAN))
		us.hand.append(sentry)
	var base := {
		"you_side": you,
		"counters": ViewAdapter.counters(_content, game.player(you).view()),
		"display": _content.display_table(),
	}
	var fight := Combat.create(game.geometry, game.config, game.registry, game.library, 2)
	fight.run([us.board, them.board], [0, 1], [us, them], [you == 0, false], [us.hand])
	if other:
		assert(fight.events.any(func(e: Dictionary) -> bool: return e.type == "summon"))
		assert(fight.events.any(func(e: Dictionary) -> bool: return e.type == "return"))
	var catalog := {}
	ViewAdapter.add_fight_cards(_content, fight.events, catalog)
	_screen.play(FightReplay.build(base, fight.events, catalog))


func _toad() -> void:
	_raider(false)
	await _through(1)
	var grove := _motion._grove
	var moves := grove.transfers
	assert(moves.size() == 3 and moves[0].deposit and moves[2].deposit)
	assert(moves[0].slot == 0 and not moves[1].deposit and moves[1].slot == 2)
	var molt := _motion._arrivals[0]
	var root := _motion._arrivals[1]
	assert(molt.molt and root.root and not root.molt)
	assert(molt.frame == moves[0].land and root.frame == moves[1].land)
	assert(grove._counter != null and not grove._counter.is_visible_in_tree())
	await _through(moves[0].start + 4)
	assert(grove._counter.is_visible_in_tree() and grove._value == 0)
	assert(grove._live == [moves[0]])
	_motion.enabled = false
	assert(not grove.is_visible_in_tree())
	_motion.enabled = true
	assert(grove.is_visible_in_tree())
	await _through(molt.frame + 4)
	assert(grove._value == 1 and molt.tab.is_visible_in_tree())
	await _through(moves[1].start + 3)
	assert(grove._live == [moves[1]] and not _motion._active.has(root))
	await _through(root.frame + 5)
	assert(grove._value == 0 and _motion._active == [root])
	assert(root.tab.is_visible_in_tree() and root.tab.get_rect().end.y < root.at.y)
	assert((root.tab.get_child(0) as GlassText).words == "Root")
	_screen.skip()
	assert(grove.transfers.is_empty() and not grove.visible and grove._counter == null)


## The same empty Compost fork as grove_cards_check. Moving the Hedge one place
## changes who spends the first Seed. The second Toad kill is conditional.
func _raider(under_hedge: bool) -> void:
	var game := _content.new_session(1)
	Trial.install(game, Trial.SHIFT)
	game.start_round()
	var us := game.player(0)
	var them := game.player(1)
	us.place(game.new_unit(game.library.get_card(&"wheat-raider"), false), 0)
	us.place(game.new_unit(game.library.get_card(&"bitter-toad"), false), 2)
	us.place(game.new_unit(game.library.get_card(&"the-old-hedge"), false), 4 if under_hedge else 5)
	them.place(game.new_unit(game.library.get_card(&"thimble-sentinel"), false), 0)
	for i: int in [1, 2]:
		them.place(game.new_unit(game.library.get_card(&"old-brock"), false), i)
	game.recruit.refresh_auras(us)
	var fight := Combat.create(game.geometry, game.config, game.registry, game.library, 1)
	fight.run([us.board, them.board], [0, 1], [us, them], [true, false])
	assert(fight.result.winner == (1 if under_hedge else 0))
	var catalog := {}
	ViewAdapter.add_fight_cards(_content, fight.events, catalog)
	_screen.play(FightReplay.build({"you_side": 0}, fight.events, catalog))
