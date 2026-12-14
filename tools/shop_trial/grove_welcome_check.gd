extends Node
## Drive the first shop through the same mouse and key events as a player.

const Game := preload("res://src/table/trial_controller.gd")
const Practice := preload("res://src/table/practice_flow.gd")
const Trial := preload("res://src/table/trial_recruit.gd")
const Welcome := preload("res://src/table/grove_welcome.gd")
const ShopSoundCheck := preload("res://tools/shop_trial/grove_shop_sound_check.gd")
const SEED := 100

var _game: Game
var _screen: RecruitScreen
var _me: PlayerState


func _ready() -> void:
	_run.call_deferred()


func _start() -> void:
	var flow := Practice.new()
	flow.content = Trial.content_for(Trial.SHIFT)
	flow.game_seed = SEED
	flow.session = flow.content.new_session(SEED)
	Trial.install(flow.session, Trial.SHIFT)
	flow.keepsakes_enabled = true
	_game = Game.new()
	_game.quiet = true
	add_child(_game)
	_game.start(flow)
	_screen = _game.recruit
	_me = flow.human()
	_screen.settle()
	await _frames(3)


func _run() -> void:
	Sound.table = {}
	GameSettings.set_drop_by_middle(false, false)
	await _start()
	assert(_game._scenario == null and _me.board_count() == 0)
	await _check_step(Welcome.Step.BUY, "buy")
	var before := ViewAdapter.recruit_state(_game.flow)
	await _toggle()
	assert(not _game._welcome.visible)
	await _toggle()
	assert(_game._welcome.visible and ViewAdapter.recruit_state(_game.flow) == before)
	var shop := _center("shop", 0)
	_move(shop)
	await _frames(12)
	assert(_screen._tips.tip.visible and not _game._welcome.visible)
	await _shot("read")
	_button(shop, true, true)
	_button(shop, false)
	assert(_me.hand.size() == 1 and _me.board_count() == 0)
	await _check_step(Welcome.Step.PLACE, "place")
	var hand := _screen.node_for("hand", 0)
	await _drag(hand.position + Vector2(hand.size.x * 0.5, 45), _center("slot", 1))
	assert(_me.board[1] != null and _me.hand.is_empty())
	await _check_step(Welcome.Step.MORE, "save")
	await _drag(_center("shop", 1), _center("slot", 5))
	assert(_me.board[5] != null and _me.board_count() == 2)
	await _check_step(Welcome.Step.FIGHT, "fight")
	# Give the incoming rival a real starter to remember, whichever seat we face.
	var session := _game.flow.session
	for player: PlayerState in session.alive_players():
		if player != _me:
			assert(session.act(player.id, {"type": "buy", "index": 0, "slot": 0}) == "")
	var swords := L1Layout.rect("right.end_turn").get_center()
	_move(swords)
	_button(swords, true)
	_button(swords, false)
	assert(_game.phase == GameController.Phase.FIGHT and not _game._welcome.is_visible_in_tree())
	_game.fight.skip()
	while _game.phase != GameController.Phase.RECRUIT:
		await get_tree().process_frame
	await _frames(5)
	assert(_game.flow.session.round_number == 2 and _game._welcome == null)
	assert(not _screen._stage.has_node("FirstShop"))
	await _scout()
	await _shot("second")
	await ShopSoundCheck.close_match(_game)
	await _two_in_hand()
	await ShopSoundCheck.close_match(_game)
	await _held_sharpen()
	await ShopSoundCheck.close_match(_game)
	print("PASS: first shop, H, reading, hand, direct buy, savings, fight, turn 2 and Sharpen.")
	get_tree().quit()


func _scout() -> void:
	_screen.settle()
	_move(Vector2.ZERO)
	await _frames(4)
	var cue := _screen._stage.get_node("ScoutRival") as Control
	assert(cue.visible and cue.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	for child: Control in cue.get_children():
		assert(child.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		assert(Rect2(Vector2.ZERO, cue.size).encloses(child.get_rect()))
	for row: Dictionary in _screen.targets_of("player"):
		if row.card.next:
			var portrait: Control = row.node
			_move(portrait.get_global_rect().get_center())
			break
	await _frames(3)
	_game._glimpse._process(Game.Glimpse.DWELL + 0.1)
	await _frames(2)
	assert(_game._glimpse.visible and not _screen._stage.has_node("ScoutRival"))
	_move(Vector2.ZERO)
	await _frames(3)
	assert(not _game._glimpse.visible and not _screen._stage.has_node("ScoutRival"))


func _two_in_hand() -> void:
	await _start()
	for i: int in 2:
		var at := _center("shop", i)
		_move(at)
		_button(at, true, true)
		_button(at, false)
		_screen.settle()
	_move(Vector2(398, 655))
	_game.request({"type": "refresh"})
	assert(_me.gold == 0 and _me.hand.size() == 2)
	await _check_step(Welcome.Step.PLACE, "two")
	var hand := _screen.node_for("hand", 0)
	await _drag(hand.position + Vector2(hand.size.x * 0.5, 45), _center("slot", 1))
	assert(_me.board_count() == 1 and _me.hand.size() == 1)
	await _check_step(Welcome.Step.HELD, "held")
	# Same board and budget with a ready reservist instead.
	var session := _game.flow.session
	_me.hand[0] = session.new_unit(session.library.get_card(&"territorial"), false)
	_game._show_recruit("")
	await _check_step(Welcome.Step.FIGHT, "reserve")


func _held_sharpen() -> void:
	await _start()
	var place := _screen.hand_place(0, 1)
	await _drag(_center("spell", 0), Vector2(place.x, place.y) + Vector2(70, 50))
	assert(_me.hand.size() == 1 and _me.hand[0].def.id == &"sp_sharpen")
	await _check_step(Welcome.Step.BUY, "no target")
	await _drag(_center("shop", 0), _center("slot", 1))
	await _check_step(Welcome.Step.SHARPEN, "held spell")
	var fighter := _me.board[1]
	var attack := fighter.attack()
	await _drag(_center("hand", 0), _center("board", 1))
	assert(_me.hand.is_empty() and fighter.attack() == attack + 2)
	await _check_step(Welcome.Step.MORE, "cast")


func _check_step(step: Welcome.Step, label: String) -> void:
	_screen.settle()
	await _frames(10)
	var cue := _game._welcome
	var message := "%s showing %s, step %d" % [label, cue.visible, cue._step]
	assert(cue.visible and cue._step == step, message)
	assert(cue.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	assert(cue.position.x >= _screen.slot_xy(3).x + _screen.card_box().x)
	assert(cue.get_rect().end.x <= L1Layout.middle().end.x)
	for text: GlassText in cue.get_children():
		assert(text.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		assert(Rect2(Vector2.ZERO, cue.size).encloses(text.get_rect()), text.words)
	await _shot(label)


func _center(zone: String, index: int) -> Vector2:
	return _screen.node_for(zone, index).get_global_rect().get_center()


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame


func _shot(_label: String) -> void:
	await get_tree().process_frame


func _toggle() -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_H
		event.pressed = down
		get_tree().root.push_input(event, true)
	await _frames(2)


func _move(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_tree().root.push_input(motion, true)


func _button(at: Vector2, down: bool, twice := false) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.double_click = twice
	get_tree().root.push_input(event, true)


func _drag(from: Vector2, to: Vector2) -> void:
	_move(from)
	_button(from, true)
	_move(to)
	await _frames(6)
	assert(_screen.is_holding() and not _game._welcome.visible)
	_button(to, false)
