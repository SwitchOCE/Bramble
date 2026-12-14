extends "res://tools/shop_trial/grove_shop_sound_check.gd"
## Run at --fixed-fps 60 with -- --ribbon. Construct two pairs, then use
## real pointer inputs for the offer, both sale zones and a fight review.

const Keeps := preload("res://tools/shop_trial/grove_keepsakes.gd")
const Motion := preload("res://tools/shop_trial/shift_motion.gd")
const View := preload("res://tools/shop_trial/grove_ribbon_view.gd")


func _run() -> void:
	Sound.table = {}
	GameSettings.set_drop_by_middle(false, false)
	var flow := _practice()
	for turn: int in 4:
		flow.start_round()
		flow.finish_round()
	var me := flow.human()
	var session := flow.session
	var scout := session.library.get_card(&"hedgerow-scout")
	var aunt := session.library.get_card(&"hayloft-aunt")
	me.place(session.new_unit(scout, true), 0)
	me.place(session.new_unit(scout, false), 2)
	me.place(session.new_unit(aunt, false), 5)
	me.hand.append(session.new_unit(aunt, false))
	me.hand.append(session.new_unit(session.library.get_card(&"bumblebee"), false))
	_start(flow)
	await _frames(32)
	if not Keeps.Ribbon.enabled():
		assert(Keeps.RIBBON not in flow.keepsake_offers())
		assert(_game._keepsakes._ribbon == null)
		await close_match(_game)
		print("PASS: no Ribbon in ordinary practice without --ribbon.")
		get_tree().quit()
		return
	await _choose(flow)
	await _sell(flow)
	await _fight(flow)
	await _trade_or_reserve(true)
	await _trade_or_reserve(false)
	await close_match(_game)
	print("PASS: Ribbon choice, sales, warning, cancel, golden, fight, replay, trade and Reserve.")
	get_tree().quit()


func _choose(flow: Practice) -> void:
	var ui := _game._keepsakes
	var choice := ui._choice
	assert(Keeps.RIBBON in flow.keepsake_offers())
	var look := choice._choice.get_node("Button_View_board") as GlassBox
	var words := look.get_child(0) as GlassText
	assert(words.words == "View shop and board" and words.size.x < look.size.x)
	await _shot("ribbon-01-choice")
	_click(look.get_global_rect().get_center())
	_move(_center("shop", 0))
	await _frames(2)
	assert(_screen._tips.hot == _screen.node_for("shop", 0))
	var badge := choice._icons[Keeps.RIBBON]
	_move(badge.get_global_rect().get_center())
	await _frames(2)
	assert(choice._previews[Keeps.RIBBON].visible and flow.turns[-1].is_empty())
	await _shot("ribbon-02-offer")
	_press_button(choice._return, "Choose_keepsake")
	_press_button(choice._choice, String(Keeps.RIBBON))
	assert(ui._ribbon != null and ui._ribbon.marked == &"" and not ui._ribbon._sale.visible)


func _sell(flow: Practice) -> void:
	var ui := _game._keepsakes
	var view := ui._ribbon
	var hand := _screen.node_for("hand", 0)
	var first := hand.position + Vector2(hand.size.x / 2.0, 45)
	var shop := _center("shop", 0)
	await _carry(first, shop)
	assert(_caption(view, 2) == "1 match for")
	assert(view._pins.size() == 1 and view._pins[0].get_parent() == _screen.node_for("board", 5))
	await _drop(shop)
	assert(view.marked == &"hayloft-aunt" and view.matches == 1)
	assert(view._sale.words == "Hayloft Aunt" and view._pins[0].is_visible_in_tree())
	await _shot("ribbon-03-mark")
	var before := RecordState.state_hash(flow.session)
	var from := _center("board", 2)
	await _carry(from, shop)
	assert(_caption(view, 1) == "Unmark Hayloft Aunt" and _caption(view, 3) == "Hedgerow Scout")
	assert(view._pins.size() == 1 and view._pins[0].get_parent() == _screen.node_for("board", 0))
	await _shot("ribbon-04-warning")
	var side := view.preview.global_position.x
	_move(_center("shop", 4))
	await _frames(12)
	assert(view.preview.global_position.x < side)
	await _drop(from)
	assert(view.preview == null and view.marked == &"hayloft-aunt")
	assert(view._pins.size() == 1 and view._pins[0].get_parent() == _screen.node_for("board", 5))
	assert(RecordState.state_hash(flow.session) == before)
	var bee := _screen.node_for("hand", 0)
	var origin := bee.position + Vector2(bee.size.x / 2.0, 45)
	await _carry(origin, shop)
	assert(_caption(view, 2) == "No match for" and view._pins.is_empty())
	assert(_caption(view, 1) == "Unmark Hayloft Aunt")
	await _shot("ribbon-05-loss")
	await _drop(origin)
	assert(RecordState.state_hash(flow.session) == before)
	GameSettings.set_drop_by_middle(true, false)
	await _carry(from, shop)
	await _drop(shop)
	assert(view.matches == 1 and view.marked == &"hedgerow-scout")
	assert(flow.human().board[0].golden and "1 on the board" in ui._example)
	_move(ui.get_global_rect().get_center())
	await _frames(3)
	assert(ui._tip.visible and ui._tip.get_global_rect().position.y >= 0)
	await _shot("ribbon-06-golden")
	_move(Vector2.ZERO)
	_toggle()
	await _frames(2)
	assert(not view._pins[0].visible and view._sale.visible)
	_toggle()
	await _frames(2)
	assert(view._pins[0].visible)


func _fight(flow: Practice) -> void:
	var session := flow.session
	var warden := session.new_unit(session.library.get_card(&"gate-warden"), false)
	warden.stats.set_attack = 31
	warden.stats.set_health = 95
	session.player(session.opponent_of(GameFlow.HUMAN)).place(warden, 1)
	_click(L1Layout.rect("right.end_turn").get_center())
	await _frames(3)
	assert(_game.phase == GameController.Phase.FIGHT)
	var motion := _game._shift_motion
	var beat := motion._ribbon
	assert(beat.is_visible_in_tree() and beat.marks.size() == 1)
	var mark := beat.marks[0]
	assert(mark.ours and "Hedgerow Scout" in mark.source and "Gate Warden" in mark.victim)
	assert(mark.death < mark.land and mark.land == motion._reprisal.strikes[0].land)
	assert(motion._reprisal.strikes[0].ribbon)
	var original := _game.fight._schedule._events.duplicate(true)
	await _shot("ribbon-07-starter")
	await _through(_game.fight, mark.land - 6)
	assert(motion._reprisal.is_visible_in_tree())
	await _shot("ribbon-08-flight")
	await _through(_game.fight, mark.land + 3)
	assert(beat.is_visible_in_tree() and motion._reprisal.is_visible_in_tree())
	await _shot("ribbon-09-hit")
	_toggle()
	assert(not beat.is_visible_in_tree())
	_toggle()
	assert(beat.is_visible_in_tree())
	while _game.phase != GameController.Phase.RECRUIT:
		await get_tree().process_frame
	_screen.settle()
	var view := _game._keepsakes._ribbon
	assert(beat.marks.is_empty() and view.marked == &"" and view._pins.is_empty())
	assert(not view._sale.visible and flow.human().counter(Keeps.TOTAL) == 1)
	_click(L1Layout.rect("right.past_boards").get_center())
	_press_button(_game._past_controls, "Watch_fight")
	await _frames(3)
	var review := _game._rewatch
	var playback: Motion
	for node: Node in review.get_children():
		if node is Motion:
			playback = node as Motion
	assert(playback != null and playback._ribbon.marks.size() == 1)
	var again := playback._ribbon.marks[0]
	assert(again.units == mark.units and again.land == mark.land and again.victim == mark.victim)
	await _through(review.fight, mark.land + 3)
	assert(playback._reprisal.visible and playback._ribbon.visible)
	await _shot("ribbon-10-replay")
	assert(review.fight._schedule._events == original)
	_press_button(review._buttons, "Skip")
	assert(playback._ribbon.marks.is_empty())
	_press_button(review._buttons, "Back_to_shop")


## The same marked unit starts a fight or steps in late. Neither half of a
## simultaneous trade can claim a second kill, even when both sides took Ribbon.
func _trade_or_reserve(trade: bool) -> void:
	var content := _game.flow.content
	var session := content.new_session(17)
	Trial.install(session, Trial.SHIFT)
	session.start_round()
	var me := session.player(0)
	var them := session.player(1)
	var card := session.library.get_card(&"territorial")
	for side: PlayerState in [me, them]:
		assert(Keeps.grant(session, side, Keeps.RIBBON))
		side.hand.append(session.new_unit(card, false))
		assert(session.act(side.id, {"type": "sell", "hand": 0}).is_empty())
		if trade:
			var starter := session.new_unit(card, false)
			starter.stats.set_health = 1
			side.place(starter, 0)
	if not trade:
		me.place(session.new_unit(session.library.get_card(&"bumblebee"), false), 0)
		me.hand.append(session.new_unit(card, false))
		var wall := session.new_unit(session.library.get_card(&"gate-warden"), false)
		wall.stats.set_attack = 31
		wall.stats.set_health = 95
		them.place(wall, 1)
	var combat := Combat.create(
		session.geometry, session.config, session.registry, session.library, 1
	)
	combat.run([me.board, them.board], [0, 1], [me, them], [true, false], [me.hand, them.hand])
	var catalog := {}
	ViewAdapter.add_fight_cards(content, combat.events, catalog)
	var replay := FightReplay.build({"you_side": 1}, combat.events, catalog)
	var screen := _game.fight
	_game._show_only(screen)
	screen.play(replay)
	await _frames(3)
	var motion := _game._shift_motion
	var marks := motion._ribbon.marks
	if trade:
		assert(marks.size() == 2 and marks[0].ours != marks[1].ours)
		assert(marks[0].land == -1 and marks[1].land == -1)
		assert(marks[0].death >= 0 and marks[1].death >= 0)
		assert(motion._reprisal.strikes.is_empty())
		await _through(screen, maxi(marks[0].death, marks[1].death) + 2)
		assert(motion._ribbon.is_visible_in_tree())
	else:
		assert(marks.size() == 1 and not marks[0].ours)
		var entry := motion._arrivals[0]
		assert(marks[0].units == [entry.key] and marks[0].death > entry.frame)
		await _through(screen, entry.frame + 3)
		assert(screen._kept_node(entry.key) != null and motion._ribbon.is_visible_in_tree())
		await _through(screen, marks[0].land + 2)
		assert(motion._reprisal.visible and "Gate Warden" in marks[0].victim)
	screen.skip()
	assert(marks.is_empty())


func _through(screen: FightScreen, frame: int) -> void:
	while screen._clock < frame:
		assert(screen.is_playing())
		await get_tree().process_frame


func _press_button(on: Control, label: String) -> void:
	var button := on.find_child("Button_" + label, true, false) as Control
	assert(button.is_visible_in_tree())
	_click(button.get_global_rect().get_center())


func _toggle() -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_H
		event.pressed = down
		get_tree().root.push_input(event, true)


func _carry(from: Vector2, to: Vector2) -> void:
	_move(from)
	_button(from, true)
	_move(to)
	await _frames(12)
	assert(_screen.is_holding() and _game._keepsakes._ribbon.preview != null)


func _drop(at: Vector2) -> void:
	_move(at)
	await _frames(9)
	_button(at, false)
	_move(Vector2.ZERO)
	await _frames(22)
	_screen.settle()


static func _caption(view: View, index: int) -> String:
	var label := view.preview.get_child(index) as GlassText
	assert(label.size.x <= 256 and label.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	return label.words


func _frames(n: int) -> void:
	for frame: int in n:
		await get_tree().process_frame


func _shot(label: String) -> void:
	var path := OS.get_environment("CAPTURES")
	if path.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var capture := get_viewport().get_texture().get_image()
	assert(capture.save_png(path.path_join(label + ".png")) == OK)
