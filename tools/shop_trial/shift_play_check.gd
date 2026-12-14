extends Node
## Headless controller check. Keep one app alive across opening switches, review and retry.

const App := preload("res://src/table/trial.gd")
const Menu := preload("res://src/table/shift_menu.gd")
const Game := preload("res://src/table/trial_controller.gd")
const Results := preload("res://src/table/practice_result.gd")
const Level := preload("res://src/table/shift_play_level.gd")
const Spell := preload("res://src/table/shift_spells.gd")

var _app := App.new()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Sound.table = {}
	assert(_partner_hints())
	add_child(_app)
	var menu := _app.screen as Menu
	await _click("Cards")
	assert(_app.browser != null and not _app.browser.in_game)
	_app.browser.select_kind(true)
	_app.browser.set_query("Second Shift")
	assert(_app.browser._list.has_node("Cell_second-shift"))
	_app.browser.set_query("Graft")
	assert(_app.browser._list.has_node("Cell_graft") == Spell.Graft.enabled())
	_app.browser.set_query("Forage")
	assert(_app.browser._list.has_node("Cell_sp_forage") != Spell.Graft.enabled())
	_escape()
	assert(_app.browser == null and _app.screen == menu)
	await _click("Practice")
	assert(menu.has_node("Stage/Button_Play_Husk_Sentry"))
	assert(menu.has_node("Stage/Button_Play_Horde-runner"))
	for variant: String in Menu.EARLIER:
		await _click("Earlier shops")
		await _click(str(Menu.EARLIER[variant][0]))
		assert(menu.comparing and menu.has_node("Stage/Button_Full_game"))
		_escape()
		assert(menu.practicing and not menu.comparing)
	_escape()
	assert(menu.has_node("Stage/Button_Play"))
	await _click("Practice")
	await _start("Play Husk Sentry")
	var guided := _app._active_field
	var first := _app.screen as Game
	var original := ViewAdapter.recruit_state(first.flow)
	assert(_book(true))
	assert(ViewAdapter.recruit_state(first.flow) == original)
	assert(_opening(first, false))
	await _retry(first, 7)
	var retried := _app.screen as Game
	assert(retried._scenario != null and _app._active_field == guided)
	assert(ViewAdapter.recruit_state(retried.flow) == original)
	_app.toggle_pause()
	await _app._switch_opponent()
	assert(_app._active_field == guided)
	assert(_opening(_app.screen as Game, true))
	_app.toggle_pause()
	await _app._switch_opponent()
	var again := _app.screen as Game
	assert(ViewAdapter.recruit_state(again.flow) == original)
	again.request({"type": "refresh"})
	assert(_step(again)["title"] == "Try your picks")
	_check_spell_drop(again)
	_escape()
	await _click("Quit to start")
	await _start("Play")
	var full := _app._active_field
	var game := _app.screen as Game
	assert(full != guided and game._scenario == null and game.flow.session.round_number == 1)
	assert(full.runs[1].id != guided.runs[1].id)
	var first_shop := ViewAdapter.recruit_state(game.flow)
	await _retry(game, 1)
	var retry := _app.screen as Game
	assert(_app._active_field == full and retry._scenario == null)
	assert(ViewAdapter.recruit_state(retry.flow) == first_shop)
	_escape()
	await _click("Quit to start")
	await _click("Practice")
	await _click("Earlier shops")
	await _start("Play turn 5")
	var old := _app.screen as Game
	assert(not _app.content.library.has(Spell.ID))
	assert(_book(false))
	assert(not old.recruit._stage.has_node("LevelSaving") and old._shift_motion == null)
	assert("15 gold" in _step(old)["action"])
	_escape()
	await _click("Quit to start")
	await _click("Practice")
	await _start("Play Husk Sentry")
	assert(_app._active_field == guided and _app.content.library.has(Spell.ID))
	assert(ViewAdapter.recruit_state((_app.screen as Game).flow) == original)
	print("PASS: level offers, home, cards, practice, both guides, full game, retry and isolation.")
	get_tree().quit()


## Controlled shop, then ordinary purchases and sales. A sale can fund the
## level without funding the extra unit, which can still be frozen.
func _partner_hints() -> bool:
	var flow := App.Practice.new()
	flow.content = App.Trial.content_for(App.Trial.SHIFT)
	flow.game_seed = 104
	flow.session = flow.content.new_session(104)
	App.Trial.install(flow.session, App.Trial.SHIFT)
	flow.start_round()
	flow.finish_round()
	var me := flow.human()
	me.tier = 4
	var game := Game.new()
	add_child(game)
	game.start(flow)
	var level := game.recruit._stage.get_node("LevelSaving") as Level
	me.shop_units[0] = &"hedgerow-scout"
	me.shop_units[1] = &"hedge-knight"
	me.place(flow.session.new_unit(flow.content.library.get_card(&"bumblebee"), false), 3)
	assert(_reserve_offer(game, level))
	me.gold = 20
	game._show_recruit("")
	assert(_savings(game, 0) and not level._amount.visible and not level._hint.visible)
	var hint := _level_words(level)
	assert("In hand, it needs Reserve." in hint and "saves 2 gold" not in hint)
	assert("Look for that keyword or cast Second Shift." in hint)
	# Isolate the capped presentation, then restore the actual shop for the sale.
	var capped := game.recruit.state.duplicate(true)
	capped["shift_savings"]["saved"] = capped["shift_savings"]["cap"]
	game.recruit.show_state(capped)
	assert(_savings(game, 0) and "full 4 gold" in _level_words(level))
	assert("In hand, it needs Reserve." not in _level_words(level))
	game._show_recruit("")
	game.request({"type": "buy", "index": 0, "slot": 0})
	assert(_savings(game, 1) and level._amount.visible)
	assert(not level._hint.visible and not level._price.visible)
	var words := _level_words(level)
	assert("19 gold · 1 short" in words and "shop slot 1" in words and "25 in all" in words)
	assert("Next turn · 18 gold (1 of 4 gold saved)" in words)
	assert("Hedgerow Scout on the board saves 1 gold." in words)
	game.request({"type": "sell", "slot": 3})
	assert(_savings(game, 1) and level._hint.visible and level._price.visible)
	assert("19 gold" in level._hint.words and level._price.words == "6 gold")
	game.request({"type": "upgrade"})
	assert(me.gold == 0 and me.tier == 5 and _savings(game, 0))
	assert("26 gold · 26 short" in _level_words(level) and "Save again" in _level_words(level))
	assert("In hand, it needs Reserve." not in _level_words(level))
	assert(not level._amount.visible and not level._hint.visible and not level._price.visible)
	# A fresh purchase can still earn an offer on a second upgrade this turn.
	me.gold = 28
	game.request({"type": "buy", "index": 1, "slot": 1})
	assert(_savings(game, 0) and level._hint.visible and level._price.words == "7 gold")
	game.request({"type": "upgrade"})
	level._process(0.0)
	assert(me.tier == 6 and not level.visible and level._pane == null)
	game.free()
	return true


## The same purchase earns the same saving in both places. Only one fills its shop slot.
func _reserve_offer(game: Game, level: Level) -> bool:
	var me := game.flow.human()
	me.gold = 22
	me.shop_units[2] = &"home-guard"
	game._show_recruit("")
	game.request({"type": "buy", "index": 2})
	assert(_savings(game, 2))
	var words := _level_words(level)
	assert("19 gold · 1 short" in words and "Next turn · 17 gold (2 of 4 gold saved)" in words)
	assert(
		"Home Guard in Reserve saves 2 gold." in words and "Only the best counts each turn" in words
	)
	assert(
		"No extra offer if you level now" in words and "Field a new recruit with a tribe." in words
	)
	assert("Level before refreshing" in words and "tier 5 unit from another tribe" in words)
	assert("shop slot 3" not in words and "in all" not in words)
	game.request({"type": "play", "hand": 0, "slot": 2})
	assert(_savings(game, 2))
	words = _level_words(level)
	assert("Home Guard on the board saves 2 gold." in words and "No extra offer" not in words)
	assert("shop slot 3" in words and "6 more gold (25 in all)" in words)
	game.request({"type": "sell", "slot": 2})
	return true


## Keep the prepared formation. Offer Sharpen regardless of the comparison spell pool.
func _check_spell_drop(game: Game) -> void:
	var screen := game.recruit
	var me := game.flow.human()
	me.shop_spells[0] = Game.ShopCast.SHARPEN
	game._show_recruit("")
	var fighter := me.board_units()[0]
	var before := fighter.attack()
	var gold := me.gold
	var local := screen._stage.get_global_transform().affine_inverse()
	for slot: int in [me.empty_slots()[0], fighter.slot]:
		screen.settle()
		var from := local * screen.node_for("spell", 0).get_global_rect().get_center()
		var to := screen.slot_xy(slot) + screen.card_box() * 0.5
		screen._input.press(from)
		screen._input.move(to)
		screen._input.release(to)
		var hit := slot == fighter.slot
		assert(me.gold == gold - int(hit) and fighter.attack() == before + 2 * int(hit))


func _level_words(level: Level) -> String:
	var lines := PackedStringArray()
	for line: GlassText in level._pane.get_children():
		lines.append(line.words)
	return " ".join(lines)


func _escape() -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ESCAPE
		event.pressed = down
		get_tree().root.push_input(event, true)


func _click(words: String) -> void:
	var layer: Control = _app.pause if _app.pause != null else _app.screen
	var button := layer.get_node("Stage/Button_" + words.replace(" ", "_")) as Control
	var at := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = at
	get_tree().root.push_input(motion, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.global_position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		get_tree().root.push_input(event, true)
		await get_tree().process_frame


func _start(words: String) -> void:
	await _click(words)
	for i: int in 40:
		if _app.screen is Game:
			return
		await get_tree().process_frame
	assert(false, "No shop after " + words)


func _book(shift: bool) -> bool:
	_app.open_browser()
	var book := _app.browser
	book.select_kind(true)
	book.select_tier(Spell.TIER)
	book.set_query("Second Shift")
	assert(book._list.has_node("Cell_second-shift") == shift)
	book.set_query("Graft")
	assert(book._list.has_node("Cell_graft") == (shift and Spell.Graft.enabled()))
	book.set_query("Forage")
	assert(book._list.has_node("Cell_sp_forage") != (shift and Spell.Graft.enabled()))
	if shift:
		assert(not _app.content.library.get_card(Spell.ID).offered)
	_app.close_browser()
	return true


func _retry(game: Game, turn: int) -> void:
	game.autoplay = true
	while _app.screen == game:
		await get_tree().process_frame
	var over := _app.screen as Results
	assert(over.boards.size() > 1 and over.boards[0]["turn"] == turn)
	over.show_board(0)
	over.retry_requested.emit(0)


func _opening(game: Game, other: bool) -> bool:
	var me := game.flow.human()
	var id := &"horde-runner" if other else &"husk-sentry"
	assert(me.gold == (26 if other else 23))
	assert(game.flow.session.rules.upgrade_cost(me) == 17)
	assert("Double-click" in _step(game)["action"])
	assert(_savings(game, 0))
	var spell := {"type": "buy", "spell": true, "index": me.shop_spells.find(Spell.ID)}
	var buy := {"type": "buy", "index": me.shop_units.find(id)}
	game.request(spell if other else buy)
	assert("Double-click" in _step(game)["action"])
	game.request(buy if other else spell)
	assert("Drag Second Shift" in _step(game)["action"])
	var unit := me.hand[1 if other else 0]
	game.request({"type": "play", "hand": 0 if other else 1, "target": unit.uid})
	assert(Spell.loaned(unit) and "swords" in _step(game)["action"])
	assert("Level for 17" in _step(game)["action"])
	assert(_savings(game, 2 if other else 1))
	var level := game.recruit._stage.get_node("LevelSaving") as Level
	assert("Next turn · %d gold" % (15 if other else 16) in _level_words(level))
	assert(
		"%s in Reserve saves %d gold." % [unit.def.name, 2 if other else 1] in _level_words(level)
	)
	game.request({"type": "play", "hand": 0, "slot": 0})
	assert("board" in _step(game)["title"])
	game.request({"type": "to_hand", "slot": 0})
	assert("Reserve" in _step(game)["title"])
	game.request({"type": "upgrade"})
	assert(_savings(game, 0))
	game.autoplay = true
	game.request({"type": "end_turn"})
	assert(game._scenario == null and game.flow.session.round_number == 8)
	assert(not Spell.loaned(unit))
	return true


func _step(game: Game) -> Dictionary:
	var guide := game._scenario
	assert(guide.get_rect().end.y <= game.recruit.geom("sill"))
	return guide._step


func _savings(game: Game, pending: int) -> bool:
	var screen := game.recruit
	screen.settle()
	var level := screen._stage.get_node("LevelSaving") as Level
	screen._pointer = L1Layout.rect("shop.tier").get_center()
	screen._tips.hover(screen._pointer)
	level._process(0.0)
	assert(screen.state["tier_up_drop"] == pending and level._pending == pending)
	assert(level._pane.visible and level._pane.get_rect().end.x < 0.0)
	var pane := Rect2(level.position + level._pane.position, level._pane.size)
	assert(pane.position.x >= screen.geom("shopL") and pane.end.y <= screen.geom("shopBot"))
	screen.forget_pointer()
	level._process(0.0)
	assert(not level._pane.visible)
	return true
