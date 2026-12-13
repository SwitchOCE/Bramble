extends Node
## Real combat, replay and both sides of the table. Run the scene at --fixed-fps 60.

const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Motion := preload("res://tools/shop_trial/shift_motion.gd")
const Keeps := preload("res://tools/shop_trial/grove_keepsakes.gd")
const Flight := preload("res://tools/shop_trial/flight.gd")

var screen: FightScreen
var motion: Motion
var flight: Flight
var flow: GameFlow


func _ready() -> void:
	if "preflight" in OS.get_cmdline_user_args():
		get_tree().quit()
		return
	RenderingServer.render_loop_enabled = false
	_run.call_deferred()


func _run() -> void:
	Sound.table = {}
	screen = FightScreen.new()
	motion = Motion.new()
	flight = Flight.new()
	flow = GameFlow.new()
	var game := GameController.new()
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(game)
	game.fight = screen
	game.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen._fit()
	game.add_child(motion)
	motion.setup(game)
	game.add_child(flight)
	flight.setup(game)
	flow.content = Trial.content_for(Trial.SHIFT)
	await _watch()
	get_tree().quit()


func _watch() -> void:
	var seals := motion._keepsakes
	for id: StringName in Keeps.IDS:
		for side: int in 2:
			screen.speed = 1.0 if side == 0 else 2.0
			_play(id, side, id == Keeps.CREST)
			var finish := screen._schedule.result_frame
			await _through(1)
			assert(seals.marks.size() == (1 if id == Keeps.SHELL else 2))
			var first := seals.marks[0]
			for i: int in seals.marks.size():
				var mark := seals.marks[i]
				assert(mark.id == id and mark.frame == first.frame)
				if id == Keeps.SHELL:
					var reserve := motion._arrivals[0]
					assert(mark.unit == reserve.key and mark.frame >= reserve.frame)
					assert(motion._arrivals[1].molt)
				else:
					assert(mark.at == screen.unit_xy(side, 4 + i))
					assert(mark.unit.is_empty() == (id == Keeps.CREST))
					if id == Keeps.CREST:
						assert(not flight._gifts.is_empty())
						assert(flight._gifts[0].land < mark.frame)
			await _through(first.frame + 10)
			assert(seals.is_visible_in_tree() and seals._lit == seals.marks)
			for mark: Motion.KeepsakeMotion.Mark in seals._lit:
				assert(mark.is_visible_in_tree() and not mark.z_as_relative)
				if not mark.unit.is_empty():
					var card := screen._kept_node(mark.unit)
					assert(card != null and mark.z_index == card.z_index + 1)
					assert(mark.pose == card.get_transform())
			if id == Keeps.SHELL and side == 0:
				await _through(first.frame + 16)
				var lunges := screen._schedule.glowing(screen._clock)
				assert(not lunges.is_empty() and not lunges.has(first.unit))
				assert(first.z_index == 1)
			var pause_time := screen._clock
			get_tree().paused = true
			await get_tree().process_frame
			assert(screen._clock == pause_time and seals._clock == pause_time)
			get_tree().paused = false
			motion.enabled = false
			assert(not seals.is_visible_in_tree())
			motion.enabled = true
			assert(seals.is_visible_in_tree())
			if side == 0:
				await _through(first.frame + seals.LIFE)
				assert(not seals.visible and seals._lit.is_empty())
			assert(finish == screen._schedule.result_frame)
			screen.skip()
			assert(seals.marks.is_empty() and not seals.is_visible_in_tree())

	_play(Keeps.CREST, 1, false)
	await _through(1)
	assert(not flight._gifts.is_empty() and seals.marks.is_empty())
	screen.skip()
	print(
		"PASS: Horn summons, Reserve Molt, both Crest heirs, ghost, pause, speed, toggle and skip"
	)


func _through(frame: int) -> void:
	while screen._clock < frame:
		await get_tree().process_frame


func _put(side: PlayerState, id: StringName, slot: int) -> Unit:
	var session := flow.session
	var unit := session.new_unit(session.library.get_card(id), false)
	if slot < 0:
		side.hand.append(unit)
	else:
		side.place(unit, slot)
	return unit


func _play(id: StringName, side: int, permanent: bool) -> void:
	var session := flow.content.new_session(1)
	flow.session = session
	Trial.install(session, Trial.SHIFT)
	session.start_round()
	var holder := session.player(side)
	var other := session.player(1 - side)
	assert(Keeps.grant(session, holder, id))
	_put(other, &"old-brock", 0)
	_put(other, &"old-brock", 1)
	_put(other, &"thimble-sentinel", 2)
	match id:
		Keeps.HORN:
			_put(holder, &"hedge-knight", 1)
			_put(holder, &"green-recruit", 0)
			_put(holder, &"harvest-piper", 6)
		Keeps.SHELL:
			_put(holder, &"green-recruit", 0)
			_put(holder, &"colour-sergeant", 1).stats.set_attack = 0
			_put(holder, &"harvest-piper", 5)
			_put(holder, &"territorial", -1)
		Keeps.CREST:
			_put(holder, &"horde-runner", 0)
			_put(holder, &"widow-thimble", 4)
			_put(holder, &"needle-sister", 5)
	for i: int in 2:
		session.recruit.refresh_auras(session.player(i))
		session.end_turn(i)
	var a := session.player(0)
	var b := session.player(1)
	var before := {"you": session.view_for(0), "opponent": session.view_for(1)}
	var fight := Combat.create(
		session.geometry, session.config, session.registry, session.library, 1
	)
	fight.run([a.board, b.board], [0, 1], [a, b], [true, permanent], [a.hand, b.hand])
	var record := {"you_side": 0, "opponent": 1, "events": fight.events, "before": before}
	var base := ViewAdapter.fight_base(flow, record)
	var catalog := {}
	ViewAdapter.add_fight_cards(flow.content, fight.events, catalog)
	screen.show_state(base)
	screen.play(FightReplay.build(base, fight.events, catalog))
