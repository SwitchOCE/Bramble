extends Node
## Run headless at --fixed-fps 60. Real fights and playback, no shop or ghost field required.

const Flight := preload("res://tools/shop_trial/flight.gd")
const Kit := preload("res://tests/content/mouse/mouse_kit.gd")
const CoreKit := preload("res://tests/core/core_kit.gd")

var _screen := FightScreen.new()
var _flight := Flight.new()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Sound.table = {}  # A fixed-fps run exits while the sound samples are still playing.
	var game := GameController.new()
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(game)
	game.fight = _screen
	game.add_child(_screen)
	game.add_child(_flight)
	_flight.setup(game)
	var plain := _play({0: "cousin", 4: "hedgerow-scout"})
	await _midway(plain, [4])
	var pill: Control = _screen._gains._tags[_flight._active[0].pill]["node"]
	assert(not pill.visible)
	_flight.enabled = false
	assert(pill.visible and not _flight._glass.visible)
	_flight.enabled = true
	assert(not pill.visible and _flight._glass.visible)
	var stopped := _screen._clock
	get_tree().paused = true
	await get_tree().process_frame
	await get_tree().process_frame
	assert(_screen._clock == stopped and _flight._glass.visible)
	get_tree().paused = false
	_screen.skip()
	assert(not _flight._glass.visible and _flight._gifts.is_empty())
	assert(_screen.state["boards"][0][4]["attack"] == 5)
	await _mixed_landing()
	var double := _play({0: "cousin", 1: "hedgerow-scout", 4: "widow-thimble", 6: "dirge-singer"})
	await _midway(double, [1, 4, 1, 4])
	assert(_flight._active[2].repeat == 1)
	assert(_flight._active[2].bow != _flight._active[0].bow)
	var land := _flight._active[0].land
	while _screen._clock < land + 2:
		await get_tree().process_frame
	assert(_flight._glass.visible and not _screen._gains._tags.is_empty())
	while _screen._clock < land + Flight.CATCH:
		await get_tree().process_frame
	assert(not _flight._glass.visible)
	assert(_screen.state["boards"][0][1]["attack"] == 7)
	_screen.skip()
	var charge := _play(
		{0: "cousin", 4: "hedgerow-scout", 5: "old-mother-needle", 6: "grandmother-hob"}
	)
	await _midway(charge, [4])
	assert(_flight._active[0].pill == "")
	_screen.skip()
	# A living giver on the far side, with faster playback.
	_screen.speed = 2.0
	var drum := _play({0: "war-drummer", 4: "cousin", 1: "hedgerow-scout"}, 1)
	await _midway(drum, [1], 4)
	assert(_screen._kept_node(_flight._active[0].source) != null)
	_screen.skip()
	_play({0: "cousin"})
	await get_tree().process_frame
	assert(_flight._gifts.is_empty() and not _flight._glass.visible)
	print("PASS: Mouse flight, toggle, pause, skip, Dirge, Widow, Mother, Hob, drummer, no heir")
	get_tree().quit()


## Brock's own two gains land four frames before the fork. All four discs are counting.
func _mixed_landing() -> void:
	var combat := _play({0: "cousin", 1: "hedgerow-scout", 4: "widow-thimble", 6: "old-brock"})
	var plan := _screen._schedule
	var before := [plan._events, plan._reveal, plan.gains, plan.tallies, plan.result_frame]
	before = before.duplicate(true)
	await _midway(combat, [1, 4])
	var land := _flight._active[0].land
	while _screen._clock < land:
		await get_tree().process_frame
	var gains := _screen._gains
	var brock := "u%d" % Kit.uid_at(combat, 0, 6)
	var other: FightGainDisc = gains._discs[brock]
	for stat: String in ["attack", "health"]:
		assert(other.discs[stat] == plan.disc_at(brock, stat, _screen._clock))
	assert(gains._rings.size() == 4 and gains._tags.size() == 4)
	for held: Dictionary in gains._tags.values():
		var total: Control = held["node"]
		assert(total.visible)
	var hidden := 0
	for ring: Node2D in gains._rings.values():
		if not ring.visible:
			hidden += 1
	assert(hidden == 2)
	for gift in _flight._gifts:
		var overlay: FightGainDisc = gains._discs[gift.heir]
		var flare: Node2D = gains._rings[gift.flare]
		var native := plan.disc_at(gift.heir, "attack", _screen._clock)
		var shown: Dictionary = overlay.discs["attack"]
		assert(not flare.visible and shown["value"] == native["value"])
		assert(shown["scale"] < native["scale"])
		_flight.enabled = false
		assert(flare.visible and overlay.discs["attack"] == native)
		_flight.enabled = true
		assert(not flare.visible and shown["scale"] < native["scale"])
	while _screen._clock < land + FightTimeline.SWELL_BACK:
		await get_tree().process_frame
	assert(_flight._glass.visible and gains._rings.is_empty())
	for gift in _flight._gifts:
		var heir := _screen._kept_node(gift.heir) as GlassCard
		assert(heir.attack == gift.attack)
	_screen.skip()
	assert(not _flight._glass.visible and _flight._active.is_empty())
	assert(before == [plan._events, plan._reveal, plan.gains, plan.tallies, plan.result_frame])


func _play(board: Dictionary, you_side: int = 0) -> Combat:
	var game := CoreKit.content(["mouse", "locust", "badger"], false).session(1)
	game.start_round()
	for slot: int in board:
		CoreKit.put(game, game.player(0), str(board[slot]), slot)
	Kit.wall(game, game.player(1), 0, 5, 1000)
	game.config.attack_limit = 1
	var combat := Kit.fight(game)
	_screen.play(FightReplay.build({"you_side": you_side}, combat.events, {}))
	return combat


func _midway(combat: Combat, slots: Array[int], source: int = 0) -> void:
	while _screen._clock == 0.0:
		await get_tree().process_frame
	assert(_flight._gifts.size() == slots.size())
	while _screen._clock < _flight._gifts[0].land - 5:
		await get_tree().process_frame
	assert(_flight._glass.visible and _flight._active.size() == slots.size())
	for i: int in slots.size():
		var gift := _flight._active[i]
		assert(gift.donor_slot == source and gift.heir_slot == slots[i])
		assert(gift.source == "u%d" % Kit.uid_at(combat, 0, source))
		assert(gift.slot == _screen.unit_xy(0, source))
		assert(gift.heir == "u%d" % Kit.uid_at(combat, 0, slots[i]))
