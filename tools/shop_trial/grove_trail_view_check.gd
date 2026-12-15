extends "res://tools/shop_trial/grove_glimpse_check.gd"
## Start at a chosen tier with spending money. Both cards come from the actual
## opening shop. Check its reader and its input targets with and without --trail.

const Trail := preload("res://src/table/grove_trail_view.gd")
const Level := preload("res://src/table/shift_play_level.gd")

var _table: RecruitScreen
var _level: Level
var _view: Trail


func _run() -> void:
	Sound.table = {}
	_app.free()
	await _open(5)
	if App.Trial.Trail.enabled():
		await _level_and_refresh()
		_game.free()
		await _open(3)
		await _read()
		await _purchase()
		_game.free()
		await _folded_offer()
	else:
		var text := await _savings()
		assert(_view == null and "extra offer" in text.to_lower())
		await _snap("original")
	print("PASS Trail reader, enabled=", App.Trial.Trail.enabled())
	get_tree().quit()


func _open(tier: int) -> void:
	var flow := GameFlow.new()
	flow.game_seed = 114
	flow.content = App.Trial.content_for(App.Trial.SHIFT)
	flow.session = flow.content.new_session(flow.game_seed)
	App.Trial.install(flow.session, App.Trial.SHIFT)
	flow.human().tier = tier
	await _start_table(flow)


func _start_table(flow: GameFlow) -> void:
	_game = Game.new()
	_game.quiet = true
	add_child(_game)
	_game.start(flow)
	_table = _game.recruit
	flow.human().gold = 60
	_game._show_recruit("")
	_table.settle()
	_move(Vector2.ZERO)
	await _frames(5)
	_level = _table._stage.get_node("LevelSaving") as Level
	_view = _table._stage.get_node_or_null("TrailOffer") as Trail


## The marker now sits above the offer. The fighter is the purchase target.
func _offer_centre() -> Vector2:
	var slot: int = _table.state.shift_savings.trail.slot
	return _table.node_for("shop", slot).get_global_rect().get_center()


## The two prices used to sit underneath the return button on this turn.
func _folded_offer() -> void:
	var flow := App.Practice.new()
	flow.game_seed = 14601
	flow.content = App.Trial.content_for(App.Trial.SHIFT)
	flow.session = flow.content.new_session(flow.game_seed)
	App.Trial.install(flow.session, App.Trial.SHIFT)
	flow.keepsakes_enabled = true
	for turn: int in 4:
		flow.start_round()
		flow.finish_round()
	flow.human().tier = 3
	flow.human().place(
		flow.session.new_unit(flow.content.library.get_card(&"husk-sentry"), false), 1
	)
	await _start_table(flow)
	var choice := _game._keepsakes._choice
	var view := choice.find_child("Button_View_board", true, false) as Control
	var back := choice.find_child("Button_Choose_keepsake", true, false) as Control
	await _click(view.get_global_rect().get_center())
	assert(choice.viewing_board())
	_move(_offer_centre())
	await _frames(6)
	assert(_view._panel.is_visible_in_tree() and _game._links.is_visible_in_tree())
	assert((_view._words.get_child(0) as GlassText).words == "Bugler")
	assert((_view._panel.get_child(4) as GlassText).words == "8 for both")
	var controls: Array[Control] = [back]
	controls.append_array(choice._icons.values())
	for control: Control in controls:
		var bounds := control.get_global_rect()
		assert(not bounds.intersects(_view._panel.get_global_rect()))
		assert(not bounds.intersects(_game._links._detail.get_global_rect()))
		assert(not bounds.intersects(L1Layout.rect("right.auras")))
		assert(not bounds.intersects(L1Layout.rect("right.past_boards")))
	assert(back.get_global_rect().encloses((back.get_child(0) as GlassText).get_global_rect()))
	await _snap("keepsake-offer")
	await _click(back.get_global_rect().get_center())
	assert(not choice.viewing_board() and flow.turns[4].is_empty())


func _savings() -> String:
	_move(_level._roundel.get_center())
	await _frames(3)
	assert(_level._pane.is_visible_in_tree())
	var lines := PackedStringArray()
	for label: GlassText in _level._pane.get_children():
		lines.append(label.words)
	return " ".join(lines)


func _level_and_refresh() -> void:
	var offer: Dictionary = _table.state.shift_savings.trail
	assert(_view._marker.words == "Tier 6 next")
	var text := await _savings()
	assert("Level savings" in text and "Levelling keeps" in text and "extra offer" not in text)
	assert(not _level._hint.visible and not _level._price.visible)
	_move(Vector2.ZERO)
	_game.request({"type": "upgrade"})
	_table.settle()
	await _frames(4)
	assert(_game.flow.human().tier == 6 and not _level.visible)
	assert(_table.state.shift_savings.trail == offer and _view.visible)
	assert(_view._marker.words == "Tier 6 next")
	_move(_offer_centre())
	await _frames(3)
	assert(_view._panel.is_visible_in_tree())
	assert((_view._words.get_child(0) as GlassText).words == offer.name)
	_game.request({"type": "refresh"})
	_table.settle()
	await _frames(4)
	assert(not _view.visible and _view._panel == null)


func _read() -> void:
	var before := RecordState.state_hash(_game.flow.session)
	assert(_table.state.shift_savings.trail.id == &"hawthorn-warden")
	assert(_view._marker.words == "Tier 4 next" and _view._marker.size.x <= 116)
	assert(
		_view.visible and _view._panel == null and _view.mouse_filter == Control.MOUSE_FILTER_IGNORE
	)
	_key(KEY_H)
	await _frames(3)
	assert(not _view.visible)
	# H hides the idle mark. Price and rules remain available on explicit hover.
	_move(_offer_centre())
	await _frames(4)
	assert(_table._tips.hot == _table.node_for("shop", 0) and _table._tips.tip.visible)
	assert(_view._panel.is_visible_in_tree())
	var panel := _view._panel
	assert(RecruitTips.window_rect(true).encloses(panel.get_global_rect()))
	assert(not panel.get_global_rect().intersects(_table._tips.last_box().get_global_rect()))
	assert(panel.get_global_rect().end.y <= _table.geom("sill"))
	assert((panel.get_child(0) as GlassText).words == "If you buy Brood Mother")
	assert((panel.get_child(3) as GlassText).words == "5 more gold")
	assert((panel.get_child(4) as GlassText).words == "9 for both")
	assert((_view._words.get_child(0) as GlassText).words == "Hawthorn Warden")
	assert(_view._words.has_node("Rules") and _view._face.attack == 6 and _view._face.health == 14)
	await _snap("linked")
	for down: bool in [true, false]:
		var alt := InputEventKey.new()
		alt.keycode = KEY_ALT
		alt.pressed = down
		get_tree().root.push_input(alt, true)
		await _frames(3)
		assert(_view._face.golden == down and _table._tips._previewing == down)
		assert(_view._face.health == (28 if down else 14))
	_key(KEY_H)
	_move(_table.node_for("shop", 1).get_global_rect().get_center())
	await _frames(3)
	assert(not _view._panel.is_visible_in_tree() and _table._tips.tip.visible)
	assert(RecordState.state_hash(_game.flow.session) == before)
	_game.flow.human().discover_options.assign([&"hedgerow-scout", &"territorial", &"home-guard"])
	_game._show_recruit("")
	_table.settle()
	await _frames(3)
	assert(_table.is_discovering() and not _view.visible)
	_game.flow.human().discover_options.clear()
	_game._show_recruit("")
	_table.settle()
	_move(Vector2.ZERO)
	await _frames(4)
	assert(_view.visible)


func _purchase() -> void:
	var at := _offer_centre()
	var hand := Vector2(660, _table.geom("sill") + 80)
	_move(at)
	await _frames(3)
	_mouse(at, true)
	_move(hand)
	await _frames(5)
	assert(_table.is_holding() and not _view.visible)
	_mouse(hand, false)
	_move(Vector2.ZERO)
	_table.settle()
	await _frames(5)
	var me := _game.flow.human()
	assert(me.gold == 56 and me.hand[0].def.id == &"brood-mother")
	assert(me.shop_units[0] == &"hawthorn-warden" and _table.state.shop_units[0].price == 5)
	assert(not _view.visible and _view._panel == null)
	var text := await _savings()
	assert("Level savings" in text and "extra offer" not in text and "marked offer" not in text)
