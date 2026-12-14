extends Node
## Headless UI check. Use the real state adapter, card marks, Guard post and spell.

const Clarity := preload("res://tools/shop_trial/shift_clarity.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Spell := preload("res://tools/shop_trial/shift_spells.gd")

var _flow := GameFlow.new()
var _screen := RecruitScreen.new()
var _game := GameController.new()


func _ready() -> void:
	_run.call_deferred()


func _unit(id: StringName) -> Unit:
	return _flow.session.new_unit(_flow.content.library.get_card(id), false)


func _run() -> void:
	Sound.table = {}
	_flow.content = Trial.content_for(Trial.SHIFT)
	_flow.session = _flow.content.new_session(1)
	Trial.install(_flow.session, Trial.SHIFT)
	_flow.start_round()
	_game.flow = _flow
	add_child(_game)
	_game.recruit = _screen
	_game.fight = FightScreen.new()
	_game.add_child(_screen)
	_game.add_child(_game.fight)
	_game.fight.hide()
	var player := _flow.human()
	var scout := _unit(&"hedgerow-scout")
	scout.stats.perm_attack = 5
	player.place(scout, 2)
	player.place(_unit(&"needle-page"), 4)
	player.slots[2].keywords.assign([&"pigeon_guard_post", &"taunt"])
	player.slots[2].renown = 3
	player.shop_spells[0] = Spell.ID
	player.hand.append(_unit(Spell.ID))
	var husk := _unit(&"husk-sentry")
	player.hand.append(husk)
	_flow.session.recruit.refresh_auras(player)
	_draw_state()
	Clarity.install(_game)
	assert(_screen.node_for("spell", 0).has_node("ShiftTab"))
	assert(_screen.node_for("hand", 0).has_node("ShiftTab"))
	assert(not _screen.node_for("hand", 1).has_node("ShiftTab"))
	var words := _hover("board", 2)
	assert("own Attack (8)" in words and "Guard post" in words and "+3/+3" in words)
	assert("Next in" not in words)
	var pane := _screen._tips.last_box()
	assert(pane.get_node("Rules") != null)
	var border := _screen.node_for("board", 2).get_node("Pill_0") as KeywordMark
	_screen._tips.show_keyword(_screen.targets_of("board")[0], border, Vector2.ZERO)
	_sync()
	assert("own Attack (8)" in _read() and "Guard post" not in _read())
	assert(_flow.act({"type": "play", "hand": 0, "target": husk.uid}) == "")
	player.hand.append(_unit(&"territorial"))
	player.hand.append(_unit(&"home-guard"))
	_draw_state()
	assert(_screen.state["shift_ready"] == 2 and _screen.state["shift_next"] == "Husk Sentry")
	assert(_screen.node_for("hand", 0).has_node("ShiftTab"))
	assert("Husk Sentry" in _hover("board", 2))
	words = _hover("hand", 0)
	assert(words.begins_with("Reserve 1 Next fight only.") and "Molt" in words)
	assert("Enemies must attack Guards first." in words and "This slot gives Guard" not in words)
	assert("Reserve 2" in _hover("hand", 1))
	assert("Over the current limit" in _hover("hand", 2))
	words = _hover("board", 4)
	assert("Pile on 1" in words and "1× per fight" in words)
	_screen.redraw()
	_sync()
	assert(_screen._front.has_node("ShiftCount"))
	assert(_flow.act({"type": "play", "hand": 0, "slot": 1}) == "")
	_draw_state()
	assert(not _screen.node_for("board", 1).has_node("ShiftTab"))
	assert("Already deployed" in _hover("board", 1))
	assert("Territorial" in _hover("board", 2))
	_swap_preview()
	print("PASS: one panel, post, own Attack, border, spell, hand order, cap, redraw, swap")
	get_tree().quit()


func _swap_preview() -> void:
	GameSettings.set_drop_by_middle(false, false)
	_flow.human().hand.append(_unit(&"horde-runner"))
	_draw_state()
	_drag(2, 1)
	assert(_screen._front.has_node("DropPreview/SwapGhost"))
	assert(not _screen._front.has_node("DropPreview/ShiftTab"))
	_screen._input.focus_lost()
	for slot: int in [3, 5]:
		assert(_flow.act({"type": "play", "hand": 0, "slot": slot}) == "")
	_draw_state()
	_drag(0, 1)
	var tab := _screen._front.get_node("DropPreview/ShiftTab") as Control
	assert((tab.get_child(0) as GlassText).words == "Husk Sentry · Reserve 1")
	assert((tab.get_child(1) as GlassText).words == "1 fight")
	_screen._input.focus_lost()
	assert(not _screen._front.has_node("DropPreview"))
	_screen.settle()
	_drag(0, 3)
	tab = _screen._front.get_node("DropPreview/ShiftTab") as Control
	assert((tab.get_child(0) as GlassText).words == "Territorial · Reserve 1")
	assert(tab.get_child_count() == 1 and tab.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	_screen._input.focus_lost()


func _drag(index: int, slot: int) -> void:
	var hand := _screen.node_for("hand", index)
	_screen._input.press(hand.position + Vector2(hand.size.x * 0.5, 45))
	_screen._pointer = _screen.slot_xy(slot) + _screen.card_box() * 0.5
	assert(_screen._input.move(_screen._pointer))
	_sync()


func _draw_state() -> void:
	_screen._tips.hide()
	var state := ViewAdapter.recruit_state(_flow)
	Clarity.prepare(state, _flow)
	_screen.show_state(state)
	Clarity.refresh(_screen)
	_screen.settle()


func _sync() -> void:
	var watcher := _screen._stage.get_node("ShiftClarity") as Clarity
	watcher._process(0)


func _hover(kind: String, index: int) -> String:
	_screen._tips.hide()
	var node := _screen.node_for(kind, index)
	_screen._tips.hover(node.position + Vector2(node.size.x / 2.0, 65))
	_sync()
	assert(_screen._tips.hot == node)
	return _read()


func _read() -> String:
	var boxes := _screen._tips.details
	assert(boxes.size() == 1 and boxes[0].name == "ShiftDetails")
	var glass := boxes[0]
	assert(glass.size.y <= L1Layout.number("left.hover.h"))
	var lines := PackedStringArray()
	for child: Control in glass.get_children():
		assert(child.get_rect().end.x <= glass.size.x and child.get_rect().end.y <= glass.size.y)
		if child is Label:
			assert(child.size.y >= 20)
			lines.append((child as Label).text)
		elif child is GlassText:
			lines.append((child as GlassText).words)
	return " ".join(lines)
