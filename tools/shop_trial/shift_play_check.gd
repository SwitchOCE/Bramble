extends Node
## Headless controller check. Keep one app alive across opening switches, review and retry.

const App := preload("res://tools/shop_trial/trial.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Menu := preload("res://tools/shop_trial/shift_menu.gd")
const Opening := preload("res://tools/shop_trial/opening.gd")
const Game := preload("res://tools/shop_trial/trial_controller.gd")
const Results := preload("res://tools/shop_trial/practice_result.gd")
const Level := preload("res://tools/shop_trial/shift_play_level.gd")
const Spell := preload("res://tools/shop_trial/shift_spells.gd")

var _app := App.new()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Sound.table = {}
	add_child(_app)
	var menu := _app.screen as Menu
	assert(menu.has_node("Stage/Button_Play_Husk_Sentry"))
	assert(menu.has_node("Stage/Button_Play_Horde-runner"))
	for variant: String in Menu.EARLIER:
		menu._earlier(variant)
		assert(menu.comparing and menu.has_node("Stage/Button_Full_game"))
		_app.toggle_pause()
		assert(not menu.comparing)
	await _app._choose(Trial.SHIFT, Opening.RELIEF)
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
	await _app._choose(Trial.SHIFT, 1)
	var full := _app._active_field
	var game := _app.screen as Game
	assert(full != guided and game._scenario == null and game.flow.session.round_number == 1)
	assert(full.runs[1].id != guided.runs[1].id)
	var first_shop := ViewAdapter.recruit_state(game.flow)
	await _retry(game, 1)
	var retry := _app.screen as Game
	assert(_app._active_field == full and retry._scenario == null)
	assert(ViewAdapter.recruit_state(retry.flow) == first_shop)
	await _app._choose(Trial.STAMPED, Opening.FORMATION)
	var old := _app.screen as Game
	assert(not _app.content.library.has(Spell.ID))
	assert(_book(false))
	assert(not old.recruit._stage.has_node("LevelSaving") and old._shift_motion == null)
	assert("15 gold" in _step(old)["action"])
	await _app._choose(Trial.SHIFT, Opening.RELIEF)
	assert(_app._active_field == guided and _app.content.library.has(Spell.ID))
	assert(ViewAdapter.recruit_state((_app.screen as Game).flow) == original)
	print("PASS: both Second Shift guides, level savings, full game, retry and variant isolation.")
	get_tree().quit()


func _book(shift: bool) -> bool:
	_app.open_browser()
	var book := _app.browser
	book.select_kind(true)
	book.select_tier(Spell.TIER)
	book.set_query("Second Shift")
	assert(book._list.has_node("Cell_second-shift") == shift)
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
	screen.forget_pointer()
	level._process(0.0)
	assert(not level._pane.visible)
	return true
