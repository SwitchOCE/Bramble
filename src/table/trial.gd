extends "res://src/main/main.gd"
## Shared table for the ordinary game and the optional study scenes.

const Trial := preload("res://src/table/trial_recruit.gd")
const Field := preload("res://src/table/field.gd")
const Practice := preload("res://src/table/practice_flow.gd")
const Results := preload("res://src/table/practice_result.gd")
const GroveResult := preload("res://src/table/grove_result.gd")
const TrialController := preload("res://src/table/trial_controller.gd")
const Menu := preload("res://src/table/shift_menu.gd")
const MenuSound := preload("res://src/table/grove_menu_sound.gd")
const Challenge := preload("res://src/table/grove_challenge.gd")
const Opening := preload("res://src/table/opening.gd")
const Spell := preload("res://src/table/shift_spells.gd")
const FIELD_SEED := 700

var _launch_args := OS.get_cmdline_user_args()
var _mode := Trial.SHIFT
var _market := false
var _turn := Opening.RELIEF
var _rematch := false
var _challenge_seed := 0
var _quiet := false
var _formation_quiet := true
var _fields: Dictionary[String, Field] = {}
var _active_field: Field
var _pending: Field
var _pending_seed: int
var _reader := Thread.new()
var _first_shop := 1
var _previous_finish := ""
var _menu_sound := MenuSound.new()


func _init() -> void:
	add_child(_menu_sound)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_cog()
	show_start()
	var args := _launch_args
	var at := args.find("--trial")
	if at < 0:
		if args.has("--autoplay"):
			_turn = 1
			_headless_autoplay = DisplayServer.get_name() == "headless"
			await start_game(true)
			return
		# The first content read loads every mechanic script. Keep the opening fan moving.
		if is_processing() and Field.can_thread() and OS.get_processor_count() >= 2:
			_reader.start(GameContent.load_default)
		return
	if at + 1 >= args.size() or (args[at + 1] != Trial.SHIFT and args[at + 1] not in Menu.EARLIER):
		printerr("Choose shift, control, visitors or stamped.")
		get_tree().quit(2)
		return
	_mode = args[at + 1]
	_rematch = args.has("--rematch")
	if _mode == Trial.SHIFT:
		if (
			args.has("--formation")
			or args.has("--two-pairs")
			or (args.has("--full-game") and (_rematch or args.has("--relief")))
		):
			printerr("Use --trial shift --relief [--rematch] or --trial shift --full-game.")
			get_tree().quit(2)
			return
		_turn = 1 if args.has("--full-game") else Opening.RELIEF
	elif args.has("--relief"):
		printerr("Use --trial shift --relief for Second Shift.")
		get_tree().quit(2)
		return
	elif args.has("--formation") or _rematch:
		if _mode != Trial.STAMPED:
			printerr("Use --trial stamped --formation for The hand-me-down.")
			get_tree().quit(2)
			return
		_turn = Opening.FORMATION
	else:
		_turn = 1 if args.has("--full-game") else (4 if args.has("--two-pairs") else 2)
	_headless_autoplay = args.has("--autoplay") and DisplayServer.get_name() == "headless"
	await start_game(args.has("--autoplay"))


func show_start() -> void:
	_challenge_seed = 0
	var menu := Menu.new()
	menu.name = "ShopChoices"
	# Only button signals. Command-line starts, prepared games and autoplay
	# also use _choose, start_game and _begin, without a player pressing Play.
	menu.chosen.connect(_menu_sound.deal.unbind(3))
	menu.challenge_requested.connect(_menu_sound.deal)
	menu.chosen.connect(_choose)
	menu.challenge_seed = Challenge.offered_seed(_launch_args)
	menu.challenge_requested.connect(_choose.bind(Trial.SHIFT, 1, false, menu.challenge_seed))
	menu.cards_requested.connect(_browse_full_game)
	menu.quit_requested.connect(quit)
	_swap(menu)
	# An embedded trial may be driving a specific match of its own.
	set_process(get_tree().current_scene == self)


## An explicit field number keeps the recording for comparisons.
func _new_field(market: bool) -> Field:
	return Field.new(_launch_args, market, market and "--field" not in _launch_args)


## Reserve just the next Play seed. Neither Cards nor Practice needs to wait for a field.
func _process(_delta: float) -> void:
	if _reader.is_alive() or not screen is Menu or browser != null or (screen as Menu).practicing:
		return
	if _pending == null:
		_finish_read()
		_pending_seed = _seed()
		var source := Field.full_seed(_pending_seed, _launch_args)
		if source < 0:
			set_process(false)
			return
		content = Trial.content_for(Trial.SHIFT, _market)
		_pending = _fields.get("shift-full")
		if _pending == null or _pending.source_seed != source:
			_pending = _new_field(_market)
			_pending.prepare(Trial.SHIFT, source)
	_pending.advance(content)
	if _pending.finished():
		set_process(false)


func _exit_tree() -> void:
	_finish_read()
	_cancel_pending()


## Join before any other content read. Retain the loaded scripts until Trial.content_for
## installs the chosen rules and art on the main thread. If unavailable, load normally.
func _finish_read() -> void:
	if _reader.is_started():
		content = _reader.wait_to_finish()


func _cancel_pending() -> void:
	if _pending != null and not _pending.finished():
		_pending.cancel()
	_pending = null


func _browse_full_game() -> void:
	_mode = Trial.SHIFT
	_finish_read()
	content = Trial.content_for(_mode, _market)
	open_browser()


func _choose(mode: String, turn: int, other := false, challenge_seed := 0) -> void:
	_mode = mode
	_turn = turn
	_rematch = other
	_challenge_seed = challenge_seed
	await start_game()


func _title() -> String:
	if _challenge_seed == Challenge.Apple.SEED:
		return "One Bad Apple"
	if _challenge_seed == Challenge.Flank.SEED:
		return "Past the Guard"
	if _challenge_seed == Challenge.SEED:
		return "Eight Attack"
	if _mode == Trial.SHIFT:
		return "Bramble" if _turn == 1 else "Second Shift"
	return "The hand-me-down" if _turn == Opening.FORMATION else str(Menu.EARLIER[_mode][0])


func open_browser() -> void:
	if browser != null:
		return
	super()
	if browser == null or _mode != Trial.SHIFT:
		return
	# A scheduled offer is absent from the ordinary random pool. List it in the
	# book without making it a random draw or touching the match's definitions.
	var session := content.new_session(0)
	var card := _list_spell(session, Spell.ID)
	var reminders: Array = card["reminders"]
	reminders.append("Look for it on odd turns from tier 3.")
	if content.library.has(Spell.Graft.ID):
		for entry: Dictionary in browser.catalog.cards:
			if entry["id"] == Spell.Graft.FORAGE:
				browser.catalog.cards.erase(entry)
				break
		_list_spell(session, Spell.Graft.ID)
	browser.catalog.cards.sort_custom(BrowserCatalog._before)


func _list_spell(session: GameSession, id: StringName) -> Dictionary:
	var card := ViewAdapter.card_from_id(content, session, String(id))
	card["token"] = false
	card["tribe"] = ""
	card["types"] = []
	browser.catalog.cards.append(card)
	return card


func _game_seed() -> int:
	if _challenge_seed != 0:
		return _challenge_seed
	if _rematch:
		return Opening.REMATCH_SEED
	if _turn > 1:
		return Opening.SEEDS[_turn]
	return _pending_seed if _pending != null else _seed()


func start_game(autoplay: bool = false) -> void:
	# Cache the latest full field separately so replaying a guide is still instant.
	set_process(false)
	_finish_read()
	var full_shift := _mode == Trial.SHIFT and _turn == 1
	# Prepared challenges also start on turn one, then play a fixed opening.
	var market := _market and full_shift and _challenge_seed == 0
	if _challenge_seed != 0 or not full_shift:
		_cancel_pending()
	if _pending == null:
		content = Trial.content_for(_mode, market)
	var value := _game_seed()
	var field_seed := Field.full_seed(value, _launch_args) if full_shift else FIELD_SEED
	if field_seed < 0:
		_failed("Use --field with a non-negative 32-bit number.")
		return
	var key := "shift-full" if full_shift else _mode
	if _challenge_seed != 0:
		key = "challenge-%d" % _challenge_seed
	if not _fields.has(key) or _fields[key].source_seed != field_seed:
		if _pending == null:
			_pending = _new_field(market)
			_pending.prepare(_mode, field_seed)
		if not _pending.finished():
			await _load_field()
		if not _pending.problem.is_empty():
			var problem := _pending.problem
			_cancel_pending()
			_failed(problem)
			return
		_fields[key] = _pending
	_pending = null
	_active_field = _fields[key]
	var flow := _active_field.match_game(content, _mode, value)
	if flow == null:
		_failed("Incompatible opponents.")
		return
	var boards: Array[Dictionary] = []
	var reason := (
		Challenge.prepare(flow, boards) if _challenge_seed != 0 else Opening.prepare(flow, _turn)
	)
	if reason != "":
		_failed(reason)
		return
	# A challenge plays its own opening. Only credit choices from the player's first shop.
	_first_shop = flow.session.round_number + 1
	_previous_finish = ""
	_begin(flow, autoplay, boards)


func _loading(title: String) -> GlassText:
	var loading := Control.new()
	loading.name = "Preparing"
	_swap(loading)
	var stage := GlassUi.stage(loading)
	GlassUi.backdrop(stage)
	GlassUi.pane(stage, Rect2(550, 404, 820, 272))
	GlassUi.title(stage, title, 960, 447, 46)
	return GlassUi.title(stage, "", 960, 561, 29, GlassUi.MUTED)


func _progress(line: GlassText, hint: String) -> void:
	if line.words != hint:
		line.words = hint
		line.refresh()
		line.position.x = roundf(960 - line.size.x / 2.0)


func _load_field() -> void:
	var line := _loading(_title())
	while not _pending.finished():
		_progress(line, "%d of 7 opponents ready" % _pending.runs.size())
		await get_tree().process_frame
		_pending.advance(content, true)


func _begin(flow: Practice, autoplay: bool, boards: Array[Dictionary] = []) -> void:
	var game := TrialController.new()
	game.opening = _turn
	game.rematch = _rematch
	game._past_boards = boards
	game.name = "Game"
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	game.autoplay = autoplay
	game.quiet = _formation_quiet if _turn >= Opening.FORMATION or _mode == Trial.SHIFT else _quiet
	game.game_finished.connect(show_result)
	game.cards_requested.connect(open_browser)
	_swap(game)
	game.start(flow)
	if _challenge_seed != 0 and Challenge.can_replay(game):
		Challenge.install(game)
	game.recruit.visibility_changed.connect(_place_cog.bind(game.recruit))
	_place_cog(game.recruit)
	print("shop trial: %s turn %d" % [_mode, flow.session.round_number])


func show_result(standings: Array[Dictionary], round_number: int) -> void:
	var game := screen as TrialController
	var flow := game.flow as Practice
	var result := GroveResult.new() if _mode == Trial.SHIFT and _turn == 1 else Results.new()
	result.name = "Result"
	result.standings = standings
	result.round_number = round_number
	result.boards = game._past_boards
	result.history = flow.turns
	result.outcomes = flow.outcomes
	result.game_seed = flow.game_seed
	result.review_content = flow.content
	if result is GroveResult:
		(result as GroveResult).previous_finish = _previous_finish
		(result as GroveResult).remember(flow, _first_shop)
	result.play_again_requested.connect(_menu_sound.deal)
	result.retry_requested.connect(_menu_sound.retry.unbind(1))
	result.play_again_requested.connect(
		_choose.bind(Trial.SHIFT, 1) if _challenge_seed != 0 else start_game
	)
	result.start_screen_requested.connect(show_start)
	result.quit_requested.connect(quit)
	result.retry_requested.connect(_retry)
	_swap(result)
	if _headless_autoplay:
		print(GHOST_GAME_FINISHED)
		get_tree().quit()


func _retry(index: int) -> void:
	var result := screen as Results
	var flow := _active_field.match_game(content, _mode, result.game_seed)
	if flow == null:
		_failed("Incompatible opponents.")
		return
	var turn := CoreUtil.to_int(result.boards[index]["turn"])
	if turn < Challenge.TURN:
		_challenge_seed = 0
	# The result screen leaves the tree before replay. Keep only the history
	# and the reviewed openings that precede the new decision.
	var earlier := result.boards.slice(0, index)
	var history := result.history
	if result is GroveResult:
		_first_shop = turn
		_previous_finish = (result as GroveResult).finish_label()
	var reason := ""
	if flow is Field.Live and turn > 1 and turn <= history.size():
		var line := _loading("Back to turn %d" % turn)
		for i: int in range(turn - 1):
			_progress(line, "Replaying fight %d of %d" % [i + 1, turn - 1])
			await get_tree().process_frame
			reason = flow.repeat_turn(history[i])
			if reason != "":
				break
	else:
		reason = flow.repeat_before(history, turn)
	if reason != "":
		_failed(reason)
		return
	_begin(flow, false, earlier)


func _failed(problem: String) -> void:
	push_error(problem)
	if _headless_autoplay:
		get_tree().quit(1)
		return
	show_start()
	GlassUi.title(screen, "Could not prepare opponents.", 960, 982, 26, GlassUi.GO)


func toggle_pause() -> void:
	if screen is Menu and browser == null:
		(screen as Menu).back()
		return
	if screen is Results:
		(screen as Results).close_review()
		return
	super()
	if pause != null and _challenge_seed != 0 and Challenge.can_replay(screen as TrialController):
		GlassUi.button(GlassUi.stage(pause), "Replay turn 7", Vector2(750, 905), 420, _restart)
	if pause != null and _turn > 1:
		var stage := GlassUi.stage(pause)
		GlassUi.button(stage, "Replay from turn %d" % _turn, Vector2(750, 905), 420, _restart)
		if _turn == Opening.RELIEF:
			var next := "Husk Sentry" if _rematch else "Horde-runner"
			GlassUi.button(stage, "Try %s instead" % next, Vector2(750, 976), 420, _switch_opponent)
		elif _turn == Opening.FORMATION:
			var opponent := "the first opponent" if _rematch else "another opponent"
			GlassUi.button(
				stage, "Restart turn 5 with %s" % opponent, Vector2(725, 976), 470, _switch_opponent
			)


func _switch_opponent() -> void:
	_rematch = not _rematch
	await _restart()


func _restart() -> void:
	_menu_sound.retry()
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
		if _turn == Opening.FORMATION or _mode == Trial.SHIFT:
			_formation_quiet = game.quiet
		else:
			_quiet = game.quiet
		get_viewport().set_input_as_handled()
		return
	super(event)
