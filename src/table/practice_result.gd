extends ResultScreen
## The player can inspect both starting formations and try a different shop decision.

signal retry_requested(index: int)

const Toolbar := preload("res://src/table/grove_result_framing.gd")

var boards: Array[Dictionary]
var history: Array[Array]
var outcomes: Dictionary[int, String]
var game_seed: int
var review_content: GameContent
var watch_fight: Callable
var _review: FightScreen
var _buttons: Control


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), GlassScreen.SURROUND)


func _build() -> void:
	super()
	if not boards.is_empty():
		GlassUi.button(
			_stage, "Review fights", Vector2(795, 997), 330, show_board.bind(boards.size() - 1)
		)


func show_board(index: int) -> void:
	if _review == null:
		_stage.hide()
		_review = GameController.FIGHT_SCENE.instantiate()
		_review.name = "Review"
		add_child(_review)
		_review._tips.content = review_content
		# Leave the entire back row clear of the controls, including keyword icons.
		_review.pivot_offset = Vector2(960, 0)
		_review.scale = Vector2(0.91, 0.91)
	_review.show_state(boards[index])
	_review.settle()
	if _buttons != null:
		remove_child(_buttons)
		_buttons.queue_free()
	_buttons = GlassUi.stage(self)
	_buttons.z_index = 8
	var turn := CoreUtil.to_int(boards[index]["turn"])
	GlassUi.title(_buttons, "Starting boards   ·   %s" % outcomes[turn], 960, 14, 24)
	var button: Callable = Toolbar.action if watch_fight.is_valid() else GlassUi.button
	var x := 290 if watch_fight.is_valid() else 412
	if index > 0:
		button.call(_buttons, "Previous", Vector2(x, 997), 220, show_board.bind(index - 1))
	x += 236
	if watch_fight.is_valid():
		button.call(_buttons, "Watch fight", Vector2(x, 997), 228, watch_fight.bind(index))
		x += 244
	button.call(
		_buttons, "Retry turn %d" % turn, Vector2(x, 997), 340, retry_requested.emit.bind(index)
	)
	button.call(_buttons, "Results", Vector2(x + 356, 997), 252, close_review)
	if index + 1 < boards.size():
		button.call(_buttons, "Next", Vector2(x + 624, 997), 220, show_board.bind(index + 1))


func close_review() -> void:
	if not _review:
		return
	for item: Control in [_review, _buttons]:
		remove_child(item)
		item.queue_free()
	_buttons = null
	_review = null
	_stage.show()
