extends "res://src/main/main.gd"
## Standalone local desktop scene. Reuse the game's controller, screens and input.

const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Field := preload("res://tools/shop_trial/field.gd")
const Practice := preload("res://tools/shop_trial/practice_flow.gd")
const Results := preload("res://tools/shop_trial/practice_result.gd")
const TrialController := preload("res://tools/shop_trial/trial_controller.gd")
const MODES: Array[String] = [Trial.CONTROL, Trial.VISITORS, Trial.STAMPED]
const TITLES: Array[String] = ["Original shop", "Two visitors", "Fixed rewards"]
const DESCRIPTIONS: Array[String] = [
	"Level before casting for a higher reward.",
	"Two offers rise a tier every other turn.",
	"The reward tier locks when you triple.",
]
const Opening := preload("res://tools/shop_trial/opening.gd")
const FORMATION_TITLE := "The hand-me-down"
const FIELD_SEED := 700

var _mode := Trial.CONTROL
var _turn := 2
var _rematch := false
var _quiet := false
var _formation_quiet := true
var _fields: Dictionary[String, Field] = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	content = GameContent.load_default()
	_make_cog()
	show_start()
	var args := OS.get_cmdline_user_args()
	var at := args.find("--trial")
	if at >= 0:
		if at + 1 >= args.size() or args[at + 1] not in MODES:
			printerr("Choose control, visitors or stamped.")
			get_tree().quit(2)
			return
		_mode = args[at + 1]
		if args.has("--formation") or args.has("--rematch"):
			if _mode != Trial.STAMPED:
				printerr("Use --trial stamped --formation for The hand-me-down.")
				get_tree().quit(2)
				return
			_turn = Opening.FORMATION
			_rematch = args.has("--rematch")
		else:
			_turn = 1 if args.has("--full-game") else (4 if args.has("--two-pairs") else 2)
		_headless_autoplay = args.has("--autoplay") and DisplayServer.get_name() == "headless"
		await start_game(args.has("--autoplay"))


func show_start() -> void:
	var menu := Control.new()
	menu.name = "ShopChoices"
	_swap(menu)
	var stage := GlassUi.stage(menu)
	GlassUi.backdrop(stage)
	GlassUi.pane(stage, Rect2(290, 105, 1340, 870))
	GlassUi.title(stage, "Bramble", 960, 121, 70)
	GlassUi.text_at(stage, FORMATION_TITLE, Vector2(385, 209), 47, GlassUi.GO)
	GlassUi.text_at(
		stage, "Spend all 15 gold on a level. Can you still win the fight?", Vector2(385, 270), 30
	)
	GlassUi.text_at(
		stage,
		"Drag the Hedgerow Scout to see who inherits its Attack.",
		Vector2(385, 314),
		25,
		GlassUi.MUTED
	)
	var play := GlassUi.button(
		stage,
		"Play turn 5",
		Vector2(1276, 259),
		252,
		_choose.bind(Trial.STAMPED, Opening.FORMATION)
	)
	GlassParts.add_lit(play, GlassParts.round_poly(play.box_size))
	GlassUi.title(stage, "The third copy", 960, 381, 32)
	GlassUi.title(
		stage,
		"Turn 2   ·   A pair and 8 gold          Turn 4   ·   Two pairs that can both triple",
		960,
		428,
		25,
		GlassUi.MUTED
	)
	for i: int in MODES.size():
		var y := 486.0 + i * 108.0
		GlassUi.text_at(stage, TITLES[i], Vector2(385, y), 34)
		GlassUi.text_at(stage, DESCRIPTIONS[i], Vector2(385, y + 48), 24, GlassUi.MUTED)
		GlassUi.button(stage, "Turn 2", Vector2(929, y + 10), 172, _choose.bind(MODES[i], 2))
		GlassUi.button(stage, "Turn 4", Vector2(1117, y + 10), 172, _choose.bind(MODES[i], 4))
		GlassUi.button(stage, "Full game", Vector2(1305, y + 10), 223, _choose.bind(MODES[i], 1))
	GlassUi.title(
		stage,
		"Esc to replay an opening   ·   H for board hints   ·   G to switch shop glass",
		960,
		813,
		23,
		GlassUi.MUTED
	)
	GlassUi.button(stage, "Quit", Vector2(850, 866), 220, quit)
	GlassUi.vignette(stage)


func _choose(mode: String, turn: int) -> void:
	_mode = mode
	_turn = turn
	_rematch = false
	await start_game()


func start_game(autoplay: bool = false) -> void:
	if not _fields.has(_mode):
		var loading := Control.new()
		_swap(loading)
		var stage := GlassUi.stage(loading)
		GlassUi.backdrop(stage)
		GlassUi.pane(stage, Rect2(550, 404, 820, 272))
		var title := FORMATION_TITLE if _turn == Opening.FORMATION else TITLES[MODES.find(_mode)]
		GlassUi.title(stage, title, 960, 447, 46)
		var field := Field.new()
		for seat: int in range(1, 8):
			var hint := "Preparing opponent %d of 7" % seat
			var line := GlassUi.title(stage, hint, 960, 561, 29, GlassUi.MUTED)
			await get_tree().process_frame
			await get_tree().process_frame
			var problem := field.add_run(content, _mode, FIELD_SEED, seat)
			line.queue_free()
			if not problem.is_empty():
				_failed(problem)
				return
		_fields[_mode] = field
	var value: int = Opening.SEEDS[_turn] if _turn > 1 else _seed()
	if _rematch:
		value = Opening.REMATCH_SEED
	var flow := _fields[_mode].match_game(content, _mode, value)
	if flow == null:
		_failed("Incompatible opponents.")
		return
	var reason := Opening.prepare(flow, _turn)
	if reason != "":
		_failed(reason)
		return
	_begin(flow, autoplay)


func _begin(flow: Practice, autoplay: bool, boards: Array[Dictionary] = []) -> void:
	var game := TrialController.new()
	game.opening = _turn
	game.rematch = _rematch
	game._past_boards = boards
	game.name = "Game"
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	game.autoplay = autoplay
	game.quiet = _formation_quiet if _turn == Opening.FORMATION else _quiet
	game.game_finished.connect(show_result)
	game.cards_requested.connect(open_browser)
	_swap(game)
	game.start(flow)
	game.recruit.visibility_changed.connect(_place_cog.bind(game.recruit))
	_place_cog(game.recruit)
	print("shop trial: %s turn %d" % [_mode, flow.session.round_number])


func show_result(standings: Array[Dictionary], round_number: int) -> void:
	var game := screen as TrialController
	var flow := game.flow as Practice
	var result := Results.new()
	result.name = "Result"
	result.standings = standings
	result.round_number = round_number
	result.boards = game._past_boards
	result.history = flow.turns
	result.outcomes = flow.outcomes
	result.game_seed = flow.game_seed
	result.play_again_requested.connect(start_game)
	result.start_screen_requested.connect(show_start)
	result.quit_requested.connect(quit)
	result.retry_requested.connect(_retry)
	_swap(result)
	if _headless_autoplay:
		print(GHOST_GAME_FINISHED)
		get_tree().quit()


func _retry(index: int) -> void:
	var result := screen as Results
	var flow := _fields[_mode].match_game(content, _mode, result.game_seed)
	if flow == null:
		_failed("Incompatible opponents.")
		return
	var turn := CoreUtil.to_int(result.boards[index]["turn"])
	var reason := flow.repeat_before(result.history, turn)
	if reason != "":
		_failed(reason)
		return
	_begin(flow, false, result.boards.slice(0, index))


func _failed(problem: String) -> void:
	push_error(problem)
	if _headless_autoplay:
		get_tree().quit(1)
		return
	show_start()
	GlassUi.title(screen, "Could not prepare opponents.", 960, 982, 26, GlassUi.GO)


func toggle_pause() -> void:
	if screen is Results:
		(screen as Results).close_review()
		return
	super()
	if pause != null and _turn > 1:
		var stage := GlassUi.stage(pause)
		GlassUi.button(stage, "Replay from turn %d" % _turn, Vector2(750, 905), 420, _restart)
		if _turn == Opening.FORMATION:
			var opponent := "the first opponent" if _rematch else "another opponent"
			GlassUi.button(
				stage, "Restart turn 5 with %s" % opponent, Vector2(725, 976), 470, _switch_opponent
			)


func _switch_opponent() -> void:
	_rematch = not _rematch
	await _restart()


func _restart() -> void:
	_close_pause()
	await start_game()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var game := screen as TrialController
	if (
		key != null
		and key.pressed
		and not key.echo
		and key.keycode == KEY_G
		and game != null
		and game.phase == GameController.Phase.RECRUIT
		and pause == null
		and browser == null
		and game.recruit._compost == null
	):
		game.quiet = not game.quiet
		if _turn == Opening.FORMATION:
			_formation_quiet = game.quiet
		else:
			_quiet = game.quiet
		get_viewport().set_input_as_handled()
		return
	super(event)
