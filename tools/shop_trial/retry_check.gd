extends Node
## Headless, through the actual controller. Check a late retry, then a retry of the first shop.

const App := preload("res://tools/shop_trial/trial.gd")
const Results := preload("res://tools/shop_trial/practice_result.gd")
const Controller := preload("res://tools/shop_trial/trial_controller.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var app := App.new()
	add_child(app)
	var args := OS.get_cmdline_user_args()
	var mode := args[0] if not args.is_empty() else Trial.STAMPED
	await app._choose(mode, 4)
	var game := app.screen as Controller
	var shops: Dictionary = {}
	game.quiet = true
	game.autoplay = true
	while app.screen == game:
		if game.phase == GameController.Phase.RECRUIT:
			var turn := game.flow.session.round_number
			if not shops.has(turn):
				shops[turn] = ViewAdapter.recruit_state(game.flow)
		await get_tree().process_frame
	var result := app.screen as Results
	var last := result.boards.size() - 1
	assert(last > 0 and result.boards[0]["turn"] == 4)
	assert(result.outcomes.has(result.round_number))
	result.show_board(last)
	assert(result._review.state["turn"] == result.round_number)
	result.show_board(last - 1)
	app.toggle_pause()
	assert(result._review == null and result._stage.visible)
	result.show_board(last)
	var final_turn := result.round_number
	result.retry_requested.emit(last)
	game = app.screen as Controller
	assert(game._past_boards.size() == last)
	assert(ViewAdapter.recruit_state(game.flow) == shops[final_turn])
	game.autoplay = true
	while app.screen == game:
		await get_tree().process_frame
	result = app.screen as Results
	result.show_board(0)
	result.retry_requested.emit(0)
	game = app.screen as Controller
	assert(game._past_boards.is_empty())
	assert(ViewAdapter.recruit_state(game.flow) == shops[4])
	print("PASS: ", mode, " reviewed, recovered turn ", final_turn, " and original turn 4")
	get_tree().quit()
