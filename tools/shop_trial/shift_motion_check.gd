extends Node
## Play the actual combat log on the real screen. Run at --fixed-fps 60 or 15.

const Motion := preload("res://tools/shop_trial/shift_motion.gd")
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
	await _through(step_in.frame + 4)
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

	_screen.speed = 2.0
	_play(1)
	await _through(1)
	var far := _motion._arrivals[0]
	assert(_motion._awards.is_empty())
	assert(not far.ours and far.at.y < step_in.at.y)
	await _through(far.frame + 1)
	assert(far.tab.is_visible_in_tree() and _motion._active == [far])
	await _through(_screen._schedule.result_frame)
	assert(not _motion._glass.visible and _motion._arrivals.is_empty())

	# A summon and a Root return share the engine's drop motion. Neither gets a Shift cue.
	_play(0, true)
	await _through(1)
	assert(_motion._arrivals.is_empty() and not _motion._glass.visible)
	_screen.skip()
	print("PASS: Reserve, Molt, gift, Renown, both sides, pause, skip, toggle, speed, summon, Root")
	get_tree().quit()


func _through(frame: int) -> void:
	while _screen._clock < frame:
		await get_tree().process_frame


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
		us.place(game.new_unit(game.library.get_card(&"blackthorn-sapling"), false), 2)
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
	var fight := Combat.create(game.geometry, game.config, game.registry, game.library, 2)
	fight.run([us.board, them.board], [0, 1], [us, them], [you == 0, false], [us.hand])
	if other:
		assert(fight.events.any(func(e: Dictionary) -> bool: return e.type == "summon"))
		assert(fight.events.any(func(e: Dictionary) -> bool: return e.type == "return"))
	var catalog := {}
	ViewAdapter.add_fight_cards(_content, fight.events, catalog)
	_screen.play(FightReplay.build({"you_side": you}, fight.events, catalog))
