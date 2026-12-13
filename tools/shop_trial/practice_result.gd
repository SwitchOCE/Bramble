extends ResultScreen
## The player can inspect both starting formations and try a different shop decision.

signal retry_requested(index: int)

var boards: Array[Dictionary]
var history: Array[Array]
var outcomes: Dictionary[int, String]
var game_seed: int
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
	if index > 0:
		GlassUi.button(_buttons, "Previous", Vector2(412, 997), 220, show_board.bind(index - 1))
	GlassUi.button(
		_buttons, "Retry turn %d" % turn, Vector2(648, 997), 340, retry_requested.emit.bind(index)
	)
	GlassUi.button(_buttons, "Results", Vector2(1004, 997), 252, close_review)
	if index + 1 < boards.size():
		GlassUi.button(_buttons, "Next", Vector2(1272, 997), 220, show_board.bind(index + 1))


func close_review() -> void:
	if not _review:
		return
	for item: Control in [_review, _buttons]:
		remove_child(item)
		item.queue_free()
	_buttons = null
	_review = null
	_stage.show()
