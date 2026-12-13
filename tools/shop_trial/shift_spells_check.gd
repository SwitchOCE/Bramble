extends SceneTree
## Headless. Run the opening through the recruit screen and real fights. Separate fixtures
## exercise invalid targets, expiry, merging and a frozen shop without relying on a seed.

const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Spells := preload("res://tools/shop_trial/shift_spells.gd")
const Field := preload("res://tools/shop_trial/field.gd")
const Opening := preload("res://tools/shop_trial/opening.gd")
const Practice := preload("res://tools/shop_trial/practice_flow.gd")
const HUSK := &"husk-sentry"

var _content := Trial.content_for(Trial.SHIFT)
var _screen: RecruitScreen
var _flow: Practice


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	assert(_content.errors.is_empty() and _content.registry.errors.is_empty())
	assert(_offers())
	assert(_targets_and_expiry())
	var field := Field.new()
	assert(field.generate(_content, Trial.SHIFT, 700).is_empty())
	for direct: bool in [true, false]:
		assert(_play_opening(field, direct))
	print("PASS: Second Shift offers, freezes, targeting, expiry, both gestures and combat")
	quit()


func _game(mode: String = Trial.SHIFT, tier: int = 3) -> GameSession:
	var content := _content if mode == Trial.SHIFT else Trial.content_for(mode)
	var game := content.new_session(985)
	Trial.install(game, mode)
	game.player(0).tier = tier
	game.player(0).gold = 40
	game.start_round()
	return game


func _offers() -> bool:
	var ordinary := _game(Trial.STAMPED)
	var game := _game()
	var me := game.player(0)
	var other := ordinary.player(0)
	assert(not ordinary.library.has(Spells.ID))
	assert(Spells.ID not in _game(Trial.SHIFT, 2).player(0).shop_spells)
	assert(me.shop_spells.count(Spells.ID) == 1 and me.shop_units == other.shop_units)
	assert(game.act(0, {"type": "refresh"}) == "")
	assert(ordinary.act(0, {"type": "refresh"}) == "")
	assert(me.shop_spells == other.shop_spells and me.shop_units == other.shop_units)
	assert(game.recruit.shop_rng(me).next_u32() == ordinary.recruit.shop_rng(other).next_u32())
	game.finish_round()
	game.start_round()
	assert(Spells.ID not in me.shop_spells)
	var full := me.shop_spells.duplicate()
	assert(game.act(0, {"type": "freeze"}) == "")
	game.finish_round()
	game.start_round()
	assert(me.shop_spells == full)
	game.finish_round()
	game.start_round()
	assert(game.act(0, {"type": "buy", "spell": true, "index": 1}) == "")
	var first := me.shop_spells[0]
	assert(game.act(0, {"type": "freeze"}) == "")
	game.finish_round()
	game.start_round()
	assert(me.shop_spells[0] == first and me.shop_spells[1] == Spells.ID)
	return true


func _targets_and_expiry() -> bool:
	for after: String in ["sell", "triple", "swap", "permanent"]:
		var game := _game()
		var me := game.player(0)
		var printed := game.new_unit(game.library.get_card(&"territorial"), false)
		var target := game.new_unit(game.library.get_card(HUSK), false)
		var other := game.new_unit(game.library.get_card(HUSK), false)
		me.place(other, 0)
		me.hand.append(printed)
		assert(game.act(0, {"type": "buy", "spell": true, "index": 0}) == "")
		var before := me.view()
		for invalid: int in [-1, printed.uid, other.uid, me.hand[1].uid]:
			assert(game.act(0, {"type": "play", "hand": 1, "target": invalid}) != "")
			assert(me.view() == before)
		me.hand.append(target)
		assert(Spells.targets(me) == [target.uid])
		assert(game.act(0, {"type": "play", "hand": 1, "target": target.uid}) == "")
		assert(Spells.loaned(target) and Spells.targets(me).is_empty())
		assert(Spells.loaned(FightSnapshot.restore_unit(FightSnapshot.unit(target), game)))
		match after:
			"sell":
				assert(game.act(0, {"type": "sell", "hand": 1}) == "")
				assert(me.find_uid(target.uid) == null)
				me.shop_units[0] = HUSK
				assert(game.act(0, {"type": "buy", "index": 0}) == "")
				assert(not Spells.loaned(me.hand[1]))
			"triple":
				me.shop_units[0] = HUSK
				assert(game.act(0, {"type": "buy", "index": 0}) == "")
				assert(me.hand[1].golden and not Spells.loaned(me.hand[1]))
			"swap":
				assert(game.act(0, {"type": "play", "hand": 1, "slot": 0, "swap": true}) == "")
				assert(me.hand[1] == other and not Spells.loaned(other))
			"permanent":
				me.shop_units[0] = &"quartermaster"
				assert(game.act(0, {"type": "buy", "index": 0, "target": target.uid}) == "")
				assert(target.has_mechanic(Spells.RESERVE))
		game.finish_round()
		game.start_round()
		assert(printed.has_mechanic(Spells.RESERVE))
		if after == "permanent":
			assert(target.has_mechanic(Spells.RESERVE))
		for unit: Unit in me.all_cards():
			assert(not Spells.loaned(unit))
	return true


func _play_opening(field: Field, direct: bool) -> bool:
	_flow = field.match_game(_content, Trial.SHIFT, 985)
	var error := Opening.prepare(_flow, Opening.RELIEF)
	assert(error == "", error)
	_flow.start_round()
	var me := _flow.human()
	assert(Spells.ID in me.shop_spells and HUSK in me.shop_units)
	_screen = RecruitScreen.new()
	_screen.state = ViewAdapter.recruit_state(_flow)
	root.add_child(_screen)
	_screen.action_requested.connect(_act)
	_screen._keeper.animate = false
	Spells.attach(_screen)
	var index := me.shop_spells.find(Spells.ID)
	var disc := _screen.node_for("spell", index) as GlassSpell
	var spell := _screen.spell_xy(index) + disc.size / 2.0
	var art := disc.art
	_screen._tips.show(_screen.card_target_at(spell, ["spell"]), spell)
	var hover := _screen._tips.tip.get_node("Card") as GlassSpell
	assert(art != null and art == hover.art and art.get_width() == 560)
	assert(not _screen._tips.details.is_empty())
	_screen._tips.hide()
	var unit := _screen.shop_xy(me.shop_units.find(HUSK)) + _screen.card_box() / 2.0
	var gold := me.gold
	_double_click(unit if direct else spell)
	_double_click(spell if direct else unit)
	var cost := _flow.session.rules.unit_price(me, _content.library.get_card(HUSK))
	assert(gold - me.gold == cost + 2 and me.hand.size() == 2)
	var shift := 1 if direct else 0
	assert((_screen.node_for("hand", shift) as GlassSpell).art == art)
	var start := _grip(shift)
	var finish := _grip(1 - shift)
	var drop := finish if direct else Vector2(1040, 450)
	_button(start, true)
	var motion := InputEventMouseMotion.new()
	motion.position = drop + _screen._frame.position
	_screen._gui_input(motion)
	_button(drop, false)
	if not direct:
		assert(_screen.is_aiming())
		_button(finish, true)
		_button(finish, false)
	assert(me.hand.size() == 1 and me.hand[0].def.id == HUSK and Spells.loaned(me.hand[0]))
	_screen.free()
	var fight := _flow.finish_round()
	var arrived := false
	for event: Dictionary in fight["events"]:
		if event["type"] == "reserve" and event["side"] == fight["you_side"]:
			if event["id"] == HUSK and event["from_hand"]:
				arrived = true
	assert(arrived)
	_flow.start_round()
	assert(not Spells.loaned(me.hand[0]))
	return true


func _act(action: Dictionary) -> void:
	var start := _flow.session.events.size()
	assert(_flow.act(action) == "")
	_screen.show_state(ViewAdapter.recruit_state(_flow, "", _flow.session.events.slice(start)))


func _double_click(at: Vector2) -> void:
	_button(at, true, true)
	_button(at, false)


func _button(at: Vector2, down: bool, twice: bool = false) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.double_click = twice
	event.position = at + _screen._frame.position
	_screen._gui_input(event)


func _grip(index: int) -> Vector2:
	var node := _screen.node_for("hand", index)
	var place := _screen.hand_place(index, _flow.human().hand.size())
	return Vector2(place.x, place.y) + Vector2(node.size.x / 2.0, 50)
