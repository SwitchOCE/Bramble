extends Node
## Real combat, replay and both sides of the table. Run the scene at --fixed-fps 60.

enum Loan { BALLISTA, BEE, MOLT, GIFTS, AURA, HOPPER, REBORN }

const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Motion := preload("res://tools/shop_trial/shift_motion.gd")
const Keeps := preload("res://tools/shop_trial/grove_keepsakes.gd")
const Flight := preload("res://tools/shop_trial/flight.gd")
const AMOUNT := {
	Loan.BALLISTA: 8,
	Loan.BEE: 2,
	Loan.MOLT: 3,
	Loan.GIFTS: 3,
	Loan.AURA: 8,
	Loan.HOPPER: 2,
	Loan.REBORN: 4,
}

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
			if id == Keeps.STANDARD:
				await _standard(side)
				continue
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
	print("PASS: Horn, Shell, Crest, Standard, ghosts, pause, speed, toggle and skip")


func _standard(side: int) -> void:
	var seals := motion._keepsakes
	var medal := Motion.KeepsakeMotion.Art.texture(Keeps.STANDARD)
	assert(medal.get_size() == Vector2(640, 640))
	for test: Loan in AMOUNT:
		_play(Keeps.STANDARD, side, false, test)
		await _through(1)
		assert(seals.marks.size() == 1 and not seals.visible)
		var mark := seals.marks[0]
		assert(mark.id == Keeps.STANDARD and mark.amount == AMOUNT[test])
		assert(mark.at == screen.unit_xy(side, 2 if test == Loan.REBORN else 0))
		await _through(mark.frame + 9)
		assert(mark.is_visible_in_tree() and mark.pose == Transform2D(0.0, mark.at))
		if test in [Loan.MOLT, Loan.GIFTS]:
			var back := motion._arrivals[0]
			assert(back.molt and mark.unit != back.key)
			await _through(back.frame + 12)
			assert(mark.is_visible_in_tree() and mark.pose == Transform2D(0.0, mark.at))
			if test == Loan.MOLT:
				assert(mark.land == -1 and mark.unit.is_empty())
				screen.skip()
				assert(seals.marks.is_empty())
				continue
			assert(not flight._gifts.is_empty() and mark.land > back.frame)
		if test in [Loan.BALLISTA, Loan.BEE]:
			var reserve := motion._arrivals[0]
			assert(mark.unit == reserve.key and mark.land >= reserve.frame)
			assert((mark.land == reserve.frame) == (test == Loan.BEE))
			assert(screen._schedule.gains.is_empty())
		await _through(mark.land + 6)
		var borrower := screen._kept_node(mark.unit) as GlassCard
		assert(mark.is_visible_in_tree() and mark.pose == borrower.get_transform())
		assert(mark.z_index == borrower.z_index + 1 and not mark.z_as_relative)
		assert(borrower.attack == (15 if test == Loan.AURA else mark.amount))
		if test == Loan.REBORN:
			assert(borrower.z_index > 0 and mark.pose != Transform2D(0.0, mark.at))
		motion.enabled = false
		assert(not mark.is_visible_in_tree())
		motion.enabled = true
		assert(mark.is_visible_in_tree())
		await _through(mark.land + seals.LIFE)
		assert(not seals.visible)
		screen.skip()
		assert(seals.marks.is_empty())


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


func _brocks(other: PlayerState) -> void:
	_put(other, &"old-brock", 0)
	_put(other, &"old-brock", 1)
	_put(other, &"thimble-sentinel", 2)


func _mice(holder: PlayerState) -> void:
	_put(holder, &"horde-runner", 0)
	_put(holder, &"widow-thimble", 4)
	_put(holder, &"needle-sister", 5)


func _loan_board(holder: PlayerState, other: PlayerState, test: Loan) -> void:
	match test:
		Loan.BALLISTA, Loan.BEE:
			_put(other, &"widow-thimble", 0)
			_put(holder, &"toothpick-ballista", 1 if test == Loan.BEE else 0)
			_put(holder, &"bumblebee", 0 if test == Loan.BEE else 1)
			_put(holder, &"territorial", -1)
		Loan.MOLT, Loan.HOPPER:
			_brocks(other)
			_put(holder, &"husk-sentry" if test == Loan.MOLT else &"green-recruit", 0)
			_put(holder, &"old-brock", 1)
		Loan.GIFTS:
			_brocks(other)
			_mice(holder)
			_put(holder, &"territorial", -1)
		Loan.AURA:
			var wall := _put(other, &"harvest-piper", 0)
			wall.stats.set_attack = 100
			wall.stats.set_health = 1000
			_put(holder, &"toothpick-ballista", 0)
			_put(holder, &"armsbearer", 4)
			_put(holder, &"the-colonel", 5)
			_put(holder, &"territorial", -1)
			holder.slots[0].renown = 2
		Loan.REBORN:
			# Two deaths. The Hopper takes its own slot. The returning Recruit
			# takes the Page's slot and immediately attacks with its loan.
			_put(other, &"flying-ace", 0)
			_put(other, &"old-brock", 1)
			_put(other, &"old-brock", 2)
			_put(holder, &"needle-page", 2)
			var recruit := _put(holder, &"green-recruit", 3)
			assert(recruit.grant(flow.session.registry, &"reborn"))


func _play(id: StringName, side: int, permanent: bool, test := Loan.BALLISTA) -> void:
	var session := flow.content.new_session(1)
	flow.session = session
	Trial.install(session, Trial.SHIFT)
	session.start_round()
	var holder := session.player(side)
	var other := session.player(1 - side)
	assert(Keeps.grant(session, holder, id))
	if id != Keeps.STANDARD:
		_brocks(other)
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
			_mice(holder)
		Keeps.STANDARD:
			_loan_board(holder, other, test)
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
