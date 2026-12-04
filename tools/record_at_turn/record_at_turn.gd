extends "res://src/main/main.gd"
## The game's main scene opened at turn N of a recorded game, on the buy screen, for tools/look
## and tools/feel (README.md beside this file). Everything on screen is the game's own: Main's
## cog, pause panel and card browser, and a GameController that starts turn N through the game's
## flow. Only Main's start is replaced: it reads the record instead of matching ghosts.
##
## The record, seat and turn come from the fields below, or else from the environment:
##   BRAMBLE_RECORD=/absolute/game.jsonl BRAMBLE_RECORD_TURN=12 [BRAMBLE_RECORD_SEAT=0]
##   [BRAMBLE_GHOST_STORE=/folder]   (an async record's ghost runs)
## A record that does not load, a missing turn, or a state that differs from the record's hash at
## that turn's start prints an ERROR line and quits with FAILED (when quit_on_failure is set).

const LoadRecord := preload("res://tools/record_at_turn/record_at_turn_load.gd")
const FAILED: int = 3
const READY_PREFIX: String = "record_at_turn: ready"

@export var record_path: String = ""
@export var seat: int = -1
@export var turn: int = -1
@export var ghost_store_path: String = ""
## Tests turn this off: a failure is then only printed and left in `failure`.
@export var quit_on_failure: bool = true

## The game on screen, null until it loaded.
var game: GameController
## Why the record did not open, "" when it did.
var failure: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	if record_path.is_empty():
		record_path = OS.get_environment("BRAMBLE_RECORD")
	if seat < 0:
		seat = _env_int("BRAMBLE_RECORD_SEAT", LoadRecord.SEAT)
	if turn < 0:
		turn = _env_int("BRAMBLE_RECORD_TURN", -1)
	if ghost_store_path.is_empty():
		ghost_store_path = OS.get_environment("BRAMBLE_GHOST_STORE")
	if record_path.is_empty() or turn < 1:
		_fail("set BRAMBLE_RECORD and BRAMBLE_RECORD_TURN (README.md beside this scene)")
		return
	var loaded: Dictionary = LoadRecord.load_record(record_path, seat, turn, ghost_store_path)
	if not CoreUtil.to_bool(loaded.get("ok", false)):
		_fail(str(loaded["message"]))
		return
	var flow: GameFlow = loaded["flow"]
	content = flow.content
	_make_cog()
	# As Main.start_game, with the record's flow in place of a matched one.
	game = GameController.new()
	game.name = "Game"
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	game.game_finished.connect(show_result)
	game.cards_requested.connect(open_browser)
	_swap(game)
	game.start(flow)
	game.recruit.visibility_changed.connect(_place_cog.bind(game.recruit))
	_place_cog(game.recruit)
	var shown_hash: String = RecordState.state_hash(flow.session)
	if shown_hash != str(loaded["start_hash"]):
		_fail(
			(
				"the state at turn %d's start differs from the record's (%s, record %s)"
				% [turn, shown_hash.left(12), str(loaded["start_hash"]).left(12)]
			)
		)
		return
	# Replay drops fight logs; a game keeps them for the fight screen.
	flow.session.keep_fight_events = true
	print(
		(
			"%s seat %d turn %d (turns %s) of %s"
			% [READY_PREFIX, seat, turn, loaded["turns"], record_path]
		)
	)


## No start screen here: going back to it, or playing again, closes the tool.
func show_start() -> void:
	get_tree().quit()


func start_game(_autoplay: bool = false) -> void:
	get_tree().quit()


func _fail(message: String) -> void:
	failure = message
	printerr("ERROR: record_at_turn: %s" % message)
	if quit_on_failure:
		get_tree().quit(FAILED)


static func _env_int(variable: String, fallback: int) -> int:
	var text: String = OS.get_environment(variable)
	return text.to_int() if text.is_valid_int() else fallback
