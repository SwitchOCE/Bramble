extends Control
## Only look back. The next pairing identifies a seat, never a board.

const Practice := preload("res://tools/shop_trial/practice_flow.gd")
const Keeps := preload("res://tools/shop_trial/grove_keepsakes.gd")
const Choice := preload("res://tools/shop_trial/grove_keepsake_view.gd")
const COPPER := Color("f2a77e")
const GOLD := Color("ffdb91")
const INK := Color("17191bf5")
const PLAIN := 166
const EXTRA := 84
const ATTACKS := &"attacks"

var guidance := true
var _game: GameController
var _screen: RecruitScreen
var _flow: Practice
var _turn := -1
var _index := -1
var _fact: Dictionary
var _lit := false
var _pressed := false


func _init(game: GameController) -> void:
	name = "Rematch"
	_game = game
	_screen = game.recruit
	_flow = game.flow as Practice
	size = Vector2(348, PLAIN)
	var x := (L1Layout.middle().position.x + _screen.slot_xy(0).x) * 0.5
	var y := (_screen.slot_xy(0).y + _screen.slot_xy(4).y + _screen.card_box().y) * 0.5
	position = (Vector2(x, y) - size * 0.5).round()
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_entered.connect(_highlight.bind(true))
	mouse_exited.connect(_highlight.bind(false))
	hide()


## Byes and ghosts have no real seat to match. Keep the most recent meeting,
## even when a retry has replaced the rest of the original game.
static func last_meeting(fights: Array, boards: Array, seat: int, turn: int) -> int:
	if seat < 0 or seat == GameFlow.HUMAN:
		return -1
	var prior := 0
	for fight: Dictionary in fights:
		var pair: Array = fight["players"]
		if GameFlow.HUMAN not in pair or seat not in pair:
			continue
		var played := CoreUtil.to_int(fight["round"])
		if played < turn and played > prior:
			prior = played
	if prior > 0:
		for i: int in boards.size():
			if boards[i]["turn"] == prior:
				return i
	return -1


func _process(_delta: float) -> void:
	var session := _flow.session
	if _turn != session.round_number:
		_turn = session.round_number
		var seat := session.opponent_of(GameFlow.HUMAN)
		_index = last_meeting(session.fights, _game._past_boards, seat, _turn)
		_fact = {}
		if _index >= 0:
			var prior := CoreUtil.to_int(_game._past_boards[_index]["turn"])
			_fact = recall(session.fights, seat, prior)
			_fill(seat, prior)
	visible = _available()


## Only this encounter. An uneventful rematch replaces any earlier story.
static func recall(fights: Array, seat: int, prior: int) -> Dictionary:
	if seat <= GameFlow.HUMAN:
		return {}
	for fight: Dictionary in fights:
		var pair: Array = fight["players"]
		if fight.round == prior and GameFlow.HUMAN in pair and seat in pair:
			var events := CoreUtil.to_array(fight.get("events", []))
			var side := pair.find(seat)
			var reward := _effect(events, side)
			var target := _target(events, side, not reward.is_empty())
			return reward if target.is_empty() else target
	return {}


## Count a landed attack once. The declaration can be interrupted, and from_attack
## alone includes Cleave and the defender's strike back. A return has a new uid.
static func _target(events: Array, side: int, has_reward: bool) -> Dictionary:
	var units := {}
	var hits: Dictionary[int, int] = {}
	var total := 0
	var pending := {}
	for event: Dictionary in events:
		match event.type:
			"combat_start":
				for unit: Variant in event.boards[side]:
					if unit is Dictionary:
						units[unit.uid] = unit
			"reserve", "summon", "return":
				if event.side == side:
					units[event.uid] = event
			"attack":
				pending = event if event.side != side and event.target_side == side else {}
			"pass", "death":
				pending = {}
			"damage":
				if (
					pending.is_empty()
					or event.side != side
					or not event.from_attack
					or event.source_uid != pending.uid
					or event.uid != pending.target_uid
					or event.amount <= 0
				):
					continue
				var uid := CoreUtil.to_int(event.uid)
				hits[uid] = hits.get(uid, 0) + 1
				total += 1
				pending = {}
	# Only a clear leader, and only a majority displaces a Keepsake reward.
	var most := 2
	var leader := -1
	for uid: int in hits:
		if hits[uid] > most:
			most = hits[uid]
			leader = uid
		elif hits[uid] == most:
			leader = -1
	if not units.has(leader) or (has_reward and most * 2 <= total):
		return {}
	# Three attacks often pick out a small early Guard. Save those for sturdy units.
	var target: Dictionary = units[leader]
	if most == 3 and CoreUtil.to_int(target.get("health", 0)) < 20:
		return {}
	return {"id": ATTACKS, "unit": target.id, "amount": most}


## Match the visible rewards in grove_keepsake_motion. A mark alone, a
## lifetime counter and a recorded rival's unearned Renown are not rewards.
static func _effect(events: Array, side: int) -> Dictionary:
	var active := &""
	var summons: Array[int] = []
	var reserves := {}
	var renown := 0
	for event: Dictionary in events:
		if event.get("side", -1) != side:
			continue
		if event.type == "stats" and event.get("mechanic") == Keeps.STANDARD:
			return {"id": Keeps.STANDARD, "unit": event.id, "amount": event.standard_attack}
		if event.type == "reserve" and event.from_hand:
			reserves[event.uid] = event.id
		if event.type == "trigger" and event.uid == -1 and event.mechanic in Keeps.IDS:
			active = StringName(str(event.mechanic))
			continue
		# A different unit's summons can be nested inside a Guard's call.
		if active == Keeps.HORN:
			if event.type == "summon" and event.id == Keeps.Locust.HOPPER:
				summons.append(CoreUtil.to_int(event.source_uid))
			elif event.type == "player_counter" and event.key == Keeps.TOTAL:
				var count := summons.count(CoreUtil.to_int(event.source_uid))
				if count > 0:
					return {"id": Keeps.HORN, "amount": count}
				return {}
		elif event.type in ["trigger", "attack", "death"]:
			active = &""
		elif event.get("source_uid", -1) == -1:
			if active == Keeps.SHELL and event.type == "uses" and event.key == Keeps.Locust.MOLT:
				if reserves.has(event.uid):
					return {"id": Keeps.SHELL, "unit": reserves[event.uid]}
			if active == Keeps.CREST and event.type == "renown" and event.permanent:
				renown += CoreUtil.to_int(event.amount)
				active = &""
	if renown > 0:
		return {"id": Keeps.CREST, "amount": renown}
	return {}


func _available() -> bool:
	return (
		_index >= 0
		and guidance
		and _game.phase == GameController.Phase.RECRUIT
		and _flow.keepsake_offers().is_empty()
		and not _screen.is_discovering()
		and not _screen.is_aiming()
		and _screen._compost == null
		and _screen._hover_allowed()
		and not _screen._tips.tip.visible
		and not _screen._tips._previewing
		and not _screen._triple.active()
	)


func _fill(seat: int, prior: int) -> void:
	for node: Node in get_children():
		remove_child(node)
		node.queue_free()
	var height := PLAIN if _fact.is_empty() else PLAIN + EXTRA
	position.y += (size.y - height) * 0.5
	size.y = height
	GlassUi.portrait(self, _flow.portrait_of(seat), Vector2(15, 18), 78, false)
	var swords := L1ColumnArt.icon(RecruitColumns.SWORDS, COPPER, 28, 2.3)
	swords.position = Vector2(104, 9)
	add_child(swords)
	GlassUi.text_at(self, "Rematch", Vector2(136, 8), 23, COPPER)
	var title := GlassUi.text_at(self, _flow.name_of(seat), Vector2(106, 38), 27)
	while title.size.x > 232 and title.font_px > 19:
		title.font_px -= 1
		title.refresh()
	var outcome := str(_flow.outcomes.get(prior, ""))
	GlassUi.text_at(self, outcome, Vector2(106, 74), 23, GlassUi.MUTED)
	if not _fact.is_empty():
		_show_fact()
	var link := GlassUi.title(self, "Review turn %d" % prior, 192, height - 45, 25, GOLD)
	var clock := L1ColumnArt.icon(L1ColumnArt.HISTORY, GOLD, 30, 2)
	clock.position = Vector2(link.position.x - 38, height - 45)
	add_child(clock)
	for child: Control in get_children():
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_highlight(false)


func _show_fact() -> void:
	var id: StringName = _fact.id
	if id == ATTACKS:
		var unit := _flow.content.library.get_card(StringName(str(_fact.unit)))
		_line("Last time, %d of your attacks" % _fact.amount, 122, GlassUi.MUTED)
		_line("hit %s." % unit.name.get_slice(",", 0), 152, GOLD)
		return
	var badge := Choice.badge(id)
	badge.position = Vector2(20, 119)
	add_child(badge)
	var subject := str(Keeps.info(id)["name"])
	if _fact.has("unit"):
		subject = _flow.content.library.get_card(StringName(str(_fact.unit))).name
	# “Their Colonel” and “Their Old Brock” keep the owner clear on a short line.
	subject = "Their " + subject.trim_prefix("The ").get_slice(",", 0)
	var words := ""
	match id:
		Keeps.HORN:
			words = "called 1 Hopper." if _fact.amount == 1 else "called %d Hoppers." % _fact.amount
		Keeps.SHELL:
			words = "gained an extra Molt."
		Keeps.STANDARD:
			words = "borrowed %d Attack." % _fact.amount
		Keeps.CREST:
			words = "gave %d Renown." % _fact.amount
	var nameplate := GlassUi.text_at(self, subject, Vector2(106, 122), 23, Choice.Art.tint(id))
	while nameplate.size.x > 232 and nameplate.font_px > 18:
		nameplate.font_px -= 1
		nameplate.refresh()
	if nameplate.size.x > 232:
		nameplate.family = "body"
		nameplate.font_px = 17
		nameplate.refresh()
	var effect := GlassUi.text_at(self, words, Vector2(106, 152), 23)
	effect.family = "body"
	effect.weight = 500
	effect.refresh()


func _line(words: String, y: int, colour: Color) -> void:
	var label := GlassUi.text_at(self, words, Vector2(0, y), 23, colour)
	while label.size.x > size.x - 28 and label.font_px > 17:
		label.font_px -= 1
		label.refresh()
	label.position.x = roundf((size.x - label.size.x) * 0.5)


func _highlight(on: bool) -> void:
	_lit = on
	if not on:
		_pressed = false
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if click.pressed:
		_pressed = _available()
	elif _pressed and Rect2(Vector2.ZERO, size).has_point(click.position) and _available():
		_highlight(false)
		_screen.forget_pointer()
		_game._open_past_boards()
		if _game.phase == GameController.Phase.PAST_BOARDS:
			_game._show_past_board(_index)


func _draw() -> void:
	var border := PackedVector2Array(
		[
			Vector2(0, 17),
			Vector2(17, 0),
			Vector2(331, 0),
			Vector2(348, 17),
			Vector2(348, size.y - 17),
			Vector2(331, size.y),
			Vector2(17, size.y),
			Vector2(0, size.y - 17)
		]
	)
	draw_colored_polygon(border, INK)
	if not _fact.is_empty():
		draw_line(Vector2(14, 111), Vector2(334, 111), Color("645240"), 2)
	var top := size.y - 55
	var button := PackedVector2Array([Vector2(0, top), Vector2(348, top)])
	button.append_array(border.slice(4))
	draw_colored_polygon(button, Color("694635") if _lit else Color("403127"))
	draw_line(Vector2(1, top), Vector2(347, top), Color("926d49"), 2)
	border.append(border[0])
	draw_polyline(border, Color("0e0d0a"), 7, true)
	draw_polyline(border, GOLD if _lit else Color("927251"), 2, true)
