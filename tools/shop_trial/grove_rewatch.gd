extends GameController
## A fight-only controller. No GameFlow, new turn or timer to advance past the result.

signal back_requested
signal retry_requested

const Flight := preload("res://tools/shop_trial/flight.gd")
const ShiftMotion := preload("res://tools/shop_trial/shift_motion.gd")
const GuardPosts := preload("res://tools/shop_trial/guard_posts.gd")
const FightTable := preload("res://tools/shop_trial/grove_fight_table.gd")
const ShiftSpells := preload("res://tools/shop_trial/shift_spells.gd")
const Toolbar := preload("res://tools/shop_trial/grove_result_framing.gd")

## A shop review can go straight back to recruiting. Only Results can retry a turn.
var back_to_shop: Callable
var _buttons: Control
var _replay: FightReplay
var _back: String
var _button: Callable = GlassUi.button


## Leave the controls clear of the back rank, including its keyword icons.
static func fit(screen: FightScreen, content: GameContent) -> void:
	# The earlier practice modes share this review but keep their original room.
	if content.library.has(ShiftSpells.ID):
		FightTable.new().install(screen)
	screen.pivot_offset = Vector2(960, 0)
	screen.scale = Vector2(0.91, 0.91)
	screen.position.y = 10
	screen._tips.content = content
	screen._stage.add_child(GuardPosts.new(screen))


func watch(opening: Dictionary, record: Dictionary, content: GameContent, reviewing: bool) -> void:
	set_process(false)
	_button = Toolbar.action if content.library.has(ShiftSpells.ID) else GlassUi.button
	_back = "Back to boards" if reviewing else "Back to results"
	var events: Array = record["events"]
	ViewAdapter.add_fight_cards(content, events, _catalog)
	_replay = FightReplay.build(
		_base(opening, CoreUtil.to_dict(events[0])),
		events,
		_catalog,
		CoreUtil.to_int(record["damage"]),
		CoreUtil.to_dict(record["loss"])
	)
	fight = FIGHT_SCENE.instantiate()
	add_child(fight)
	fit(fight, content)
	var shift := ShiftMotion.new()
	add_child(shift)
	shift.setup(self)
	var flight := Flight.new()
	add_child(flight)
	flight.setup(self)
	fight.result_shown.connect(_controls.bind(true))
	_play()


## FightReplay updates counters and slots in its base. Keep the saved shop review intact.
## Its first step put stat sources on the cards and shows the round's settled leaderboard.
static func _base(opening: Dictionary, first: Dictionary) -> Dictionary:
	var base := opening.duplicate(true)
	var sources := {}
	for side: int in 2:
		for unit: Variant in first["boards"][side]:
			if unit is Dictionary:
				var card: Dictionary = opening["boards"][side][unit["slot"]]
				if card.has("recruit_sources"):
					sources[unit["recruit_uid"]] = card["recruit_sources"]
	base["recruit_sources"] = sources
	# The portrait strike will subtract damage once. Restore the two pre-fight totals.
	for row: Dictionary in base["players"]:
		if row["you"]:
			row["health"] = opening["health"]
		elif row["name"] == opening["opponent"]["name"]:
			row["health"] = opening["opponent"]["health"]
	return base


func _play() -> void:
	fight.play(_replay)
	_controls()


func _controls(done: bool = false) -> void:
	if _buttons != null:
		remove_child(_buttons)
		_buttons.queue_free()
	_buttons = GlassUi.stage(self)
	_buttons.z_index = 8
	GlassUi.title(_buttons, "Replay", 960, 8, 26)
	_button.call(_buttons, _back, Vector2(386, 997), 260, back_requested.emit)
	if done:
		_button.call(_buttons, "Watch again", Vector2(830, 997), 260, _play)
	else:
		var label := "Pause" if fight.is_processing() else "Resume"
		_button.call(_buttons, label, Vector2(662, 997), 170, _pause)
		var speed := "½" if fight.speed < 1.0 else str(int(fight.speed))
		_button.call(_buttons, "Speed %s×" % speed, Vector2(848, 997), 200, _speed)
		_button.call(_buttons, "Skip", Vector2(1064, 997), 162, _skip)
	if back_to_shop.is_valid():
		_button.call(_buttons, "Back to shop", Vector2(1242, 997), 292, back_to_shop)
	else:
		var retry := "Retry turn %d" % fight.state["turn"]
		_button.call(_buttons, retry, Vector2(1242, 997), 292, retry_requested.emit)


func _pause() -> void:
	fight.set_process(not fight.is_processing())
	_controls()


func _speed() -> void:
	fight.speed = 0.5 if fight.speed == 2.0 else fight.speed * 2.0
	_controls()


func _skip() -> void:
	fight.set_process(true)
	fight.skip()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != KEY_SPACE:
		return
	if fight != null and fight._compost == null:
		get_viewport().set_input_as_handled()
		_skip()
