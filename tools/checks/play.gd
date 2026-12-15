extends Node
## Follow the configured launch scene. Only the intervening shops use debug autoplay.
## Run with --headless --fixed-fps 15 and no game arguments. A seed can reproduce a failure.

const Table := preload("res://src/table/trial.gd")
const Game := preload("res://src/table/trial_controller.gd")
const Result := preload("res://src/table/grove_result.gd")
const Market := preload("res://src/table/market.gd")
const Keepsakes := preload("res://src/table/grove_keepsakes.gd")

var _app: Table


func _ready() -> void:
	_play.call_deferred()


func _play() -> void:
	# Repeat the ordinary sequence of random games without pinning Play again to one seed.
	seed(2026)
	# Leave the driver attached to root while the real scene takes over current_scene.
	var tree := get_tree()
	tree.current_scene = null
	var path := str(ProjectSettings.get_setting("application/run/main_scene"))
	if tree.change_scene_to_file(path) != OK:
		push_error("Cannot open " + path)
		tree.quit(1)
		return
	await tree.scene_changed
	_app = tree.current_scene as Table
	assert(_app != null and _app.screen is Table.Menu, "Expected Play on the starting screen")
	var game := await _open("Play")
	var original := game.flow as Table.Practice
	await _buy_and_fight(game)

	# Pause at the natural offer before the bot can pick. The replay must restore the
	# same shop, formation, opponents and choices before either Keepsake takes effect.
	game.autoplay = true
	while _app.screen == game and original.keepsake_offers().is_empty():
		await tree.process_frame
	assert(_app.screen == game, "No Keepsake choice before the end of the game")
	game.autoplay = false
	var turn := original.session.round_number
	var lobby := RecordState.state_hash(original.session)
	var shop := ViewAdapter.recruit_state(original)
	var options := original.keepsake_offers()
	assert(options.size() == 2 and options[0] != options[1])
	await _pick(game, options[0])
	var result := await _finish(game)
	var finish := result.finish_label()
	await _press(result._stage, "See boards")
	var at := CoreUtil.to_int(result.boards[result.featured]["turn"])
	for i: int in absi(at - turn):
		await _press(result._buttons, "Previous" if at > turn else "Next")
	assert(result._review.state["turn"] == turn)
	# Colour Sergeant trains returning allies in Play. Both Alt previews
	# must use this match's version even after leaving the live table.
	var query := {"kind": "board", "card": {"id": "colour-sergeant"}}
	var expected := ViewAdapter.printed_unit(original.content, "colour-sergeant", true)
	var review := result._review
	assert(review._tips._golden_for(query) == expected)
	review._open_compost()
	assert(review._compost._tips._golden_for(query) == expected)
	review._close_compost()
	await _press(result._buttons, "Retry turn %d" % turn)
	assert(_app.screen.name == "Preparing")
	for frame: int in turn + 2:
		if _app.screen is Game:
			break
		await tree.process_frame
	assert(_app.screen is Game)
	game = _app.screen as Game
	var retry := game.flow as Table.Practice
	assert(retry.game_seed == original.game_seed and retry.session != original.session)
	assert(RecordState.state_hash(retry.session) == lobby)
	assert(ViewAdapter.recruit_state(retry) == shop and retry.keepsake_offers() == options)
	await _pick(game, options[1])
	result = await _finish(game)
	assert(result.previous_finish == finish)
	var changed := result.finish_label()
	var fresh := await _open("Play again")
	assert(fresh.flow != original and fresh.flow != retry and _app._previous_finish.is_empty())
	if OS.get_cmdline_user_args().has("--seed"):
		assert(fresh.flow.game_seed == original.game_seed)
	else:
		assert(fresh.flow.game_seed != original.game_seed)
		assert(_app._active_field.source_seed == Table.Field.full_seed(fresh.flow.game_seed, []))
	var first := "%s (%s)" % [Keepsakes.info(options[0])["name"], finish]
	var second := "%s (%s)" % [Keepsakes.info(options[1])["name"], changed]
	# Play again starts a deal cue on the persistent menu player. Audio uses real
	# time, so yield wall time too or --fixed-fps can exhaust --quit-after first.
	while _app._menu_sound.playing:
		OS.delay_msec(10)
		await tree.process_frame
	print(
		(
			"play: PASS seed %d, retry turn %d, %s then %s, Play again seed %d"
			% [original.game_seed, turn, first, second, fresh.flow.game_seed]
		)
	)
	tree.quit()


func _open(label: String) -> Game:
	await _press(_app.screen, label)
	while not _app.screen is Game:
		await get_tree().process_frame
	var game := _app.screen as Game
	var field := _app._active_field
	var session := game.flow.session
	assert(game.phase == GameController.Phase.RECRUIT and session.round_number == 1)
	assert(game._scenario == null and game._past_boards.is_empty() and not game.autoplay)
	assert(game.flow.human().board_count() == 0 and game.flow.human().hand.is_empty())
	assert(session.rules is Table.Trial.Trail and session.runs.is_empty())
	assert(session.config.income_fast_until == 11)
	assert(Table.Trial.compatible(_app.content, Table.Trial.SHIFT, true))
	var offers := game.flow.human().shop_spells
	assert(offers.size() == 2 and offers[0] != offers[1] and PlayerState.NO_CARD not in offers)
	var buyers := Table.Field.lineup(Table.Trial.SHIFT, field.source_seed, field._args)
	for buyer: String in buyers:
		assert(buyers.count(buyer) == 1)
	var live := game.flow as Table.Field.Live
	assert(live != null and live.policies == buyers and buyers.size() == 7)
	assert(field.runs.is_empty() and field._workers.is_empty())
	for rival: PlayerState in session.players.slice(1):
		assert(rival.board_count() == 0 and not rival.turn_ended)
	return game


func _buy_and_fight(game: Game) -> void:
	var me := game.flow.human()
	var gold := me.gold
	var offer := me.shop_units[0]
	await _drag_to_fighter(game.recruit, "shop", "slot")
	assert(me.gold < gold and me.board[1] != null and me.board[1].def.id == offer)
	var fighter := me.board[1]
	var attack := fighter.attack()
	var health := fighter.health()
	gold = me.gold
	var spell := me.shop_spells[0]
	var price := game.flow.session.library.get_card(spell).cost
	await _drag_to_fighter(game.recruit, "spell", "board")
	assert(me.gold == gold - price and me.hand.is_empty())
	assert(me.shop_spells[0] == PlayerState.NO_CARD)
	match spell:
		&"sp_sharpen":
			assert(fighter.attack() == attack + 2 and fighter.health() == health + 2)
		Market.HazardPay.ID:
			assert(fighter.has_mechanic(Market.HazardPay.MARK))
		_:
			assert(fighter.has_mechanic(Market.FirstSpells.GRANTS[spell]))
	await _click(L1Layout.rect("right.end_turn").get_center())
	assert(game.phase == GameController.Phase.FIGHT and game.fight.is_visible_in_tree())
	for rival: PlayerState in game.flow.session.players.slice(1):
		assert(rival.turn_ended and rival.board_count() > 0)
	while game.phase != GameController.Phase.RECRUIT:
		await get_tree().process_frame
	assert(game.flow.session.round_number == 2 and game._past_boards.size() == 1)
	for mark: StringName in [
		Market.FirstSpells.COAT, Market.FirstSpells.SWAP, Market.HazardPay.MARK
	]:
		assert(not fighter.has_mechanic(mark))


func _drag_to_fighter(screen: RecruitScreen, source: String, destination: String) -> void:
	screen.settle()
	await get_tree().process_frame
	var from := screen.node_for(source, 0).get_global_rect().get_center()
	var to := screen.node_for(destination, 1).get_global_rect().get_center()
	_move(from)
	_button(from, true)
	_move(to)
	await get_tree().process_frame
	assert(screen.is_holding())
	_button(to, false)


func _pick(game: Game, id: StringName) -> void:
	# Wait for the sliding buttons to settle before pressing one.
	await get_tree().create_timer(0.5).timeout
	await _press(game, String(id))
	assert(Keepsakes.chosen(game.flow.human()) == id)


func _finish(game: Game) -> Result:
	var flow := game.flow
	game.autoplay = true
	while _app.screen == game:
		await get_tree().process_frame
	var result := _app.screen as Result
	assert(flow.is_over() and result != null and result.standings.size() == 8)
	assert(result.your_place() in range(1, 9) and result.your_place() == flow.human().placement)
	return result


func _press(parent: Control, words: String) -> void:
	var control := parent.find_child("Button_" + words.replace(" ", "_"), true, false) as Control
	assert(control != null and control.is_visible_in_tree(), "No visible button for " + words)
	await _click(control.get_global_rect().get_center())


func _click(at: Vector2) -> void:
	_move(at)
	for down: bool in [true, false]:
		_button(at, down)
		await get_tree().process_frame


func _move(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_tree().root.push_input(motion, true)


func _button(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	get_tree().root.push_input(event, true)
