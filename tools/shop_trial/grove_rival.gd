extends Control
## Only look back. The next pairing identifies a seat, never a board.

const Practice := preload("res://tools/shop_trial/practice_flow.gd")
const Keeps := preload("res://tools/shop_trial/grove_keepsakes.gd")
const Choice := preload("res://tools/shop_trial/grove_keepsake_view.gd")
const Footnote := preload("res://tools/shop_trial/grove_footnote.gd")
const Glimpse := preload("res://tools/shop_trial/grove_glimpse.gd")
const COPPER := Color("f2a77e")
const GOLD := Color("ffdb91")
const INK := Color("17191bf5")
const REVIEW := 55
const HEADER := 78
const RESULT := 33
const EXTRA := 84
const ATTACKS := &"attacks"
const FELL := &"fell"

var guidance := true
var _game: GameController
var _screen: RecruitScreen
var _flow: Practice
var _turn := -1
var _shown := -1
var _index := -1
var _fact: Dictionary
var _recent: Dictionary
var _count := -1
var _divider := 0
var _lit := false
var _pressed := false


func _init(game: GameController) -> void:
	name = "Rematch"
	_game = game
	_screen = game.recruit
	_flow = game.flow as Practice
	size = Vector2(348, HEADER + RESULT + REVIEW)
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
		_recent = Glimpse.last(session.fights, _turn, seat, session.geometry)
		_fact = {}
		_shown = -1
	if _shown != _screen.shown_count() and (_index >= 0 or not _recent.is_empty()):
		var first := _shown == -1
		_shown = _screen.shown_count()
		var seat := session.opponent_of(GameFlow.HUMAN)
		var prior := -1
		var fact := {}
		if _index >= 0:
			prior = CoreUtil.to_int(_game._past_boards[_index]["turn"])
			fact = recall(session.fights, seat, prior, _flow.human())
		var count := _our_count() if _recent.has("fury") else -1
		if first or _fact != fact or _count != count:
			_fact = fact
			_count = count
			_fill(seat, prior)
	visible = _available()


## Grudge.prepare already counted this board for the unit reminders.
func _our_count() -> int:
	for card: Variant in _screen.state.get("board", []):
		if card is Dictionary:
			var unit: Dictionary = card
			return CoreUtil.to_int(unit.get("grove_count", -1))
	return 0


## Only this encounter. An uneventful rematch replaces any earlier story.
static func recall(fights: Array, seat: int, prior: int, player: PlayerState = null) -> Dictionary:
	if seat <= GameFlow.HUMAN:
		return {}
	for fight: Dictionary in fights:
		var pair: Array = fight["players"]
		if fight.round == prior and GameFlow.HUMAN in pair and seat in pair:
			var events := CoreUtil.to_array(fight.get("events", []))
			var side := pair.find(seat)
			var reward := _effect(events, side)
			var target := _target(events, side, not reward.is_empty())
			if not target.is_empty():
				return target
			if not reward.is_empty() or player == null or fight.get("loser") != GameFlow.HUMAN:
				return reward
			return _missed(events, pair.find(GameFlow.HUMAN), player)
	return {}


## A chance to change the order: another ally took a regular turn first.
## Track the opening Attack leader by combat uid, then check the same recruit
## still occupies the player's board. A fresh copy can't inherit this story.
static func _missed(events: Array, side: int, player: PlayerState) -> Dictionary:
	if events.is_empty() or events[0].type != "combat_start":
		return {}
	var leader := {}
	var best := 0
	for unit: Variant in events[0].boards[side]:
		if not unit is Dictionary or CoreUtil.to_dict(unit).get("attack", 0) < best:
			continue
		leader = {} if unit.attack == best else unit
		best = unit.attack
	if best < 12 or leader.is_empty() or leader.get("side") != side or "taunt" in leader.keywords:
		return {}
	var held := player.find_uid(CoreUtil.to_int(leader.recruit_uid))
	if (
		held == null
		or held not in player.board
		or held.def.id != leader.id
		or held.has_death_effect()
		or held.has_mechanic(&"mouse_pikeman")
	):
		return {}
	if not _fell_before_turn(events, side, leader):
		return {}
	return {"id": FELL, "unit": leader.id, "amount": best, "uid": leader.uid}


static func _fell_before_turn(events: Array, side: int, leader: Dictionary) -> bool:
	var earlier := false
	var fell := false
	for event: Dictionary in events:
		if event.get("side") != side:
			continue
		if event.type == "return" and event.from_uid == leader.uid:
			return false
		if event.type == "attack" and not event.out_of_turn and event.slot < leader.slot:
			earlier = true
		if event.get("uid") != leader.uid:
			continue
		# Even an interrupted or out-of-turn attack counts. A strike back doesn't.
		if event.type in ["attack", "instead_of_attack"]:
			return false
		# Only quote the opening number if it still held when the unit fell.
		if event.type in ["stats", "buff"] and event.attack != leader.attack:
			return false
		if event.type == "death":
			fell = earlier and not event.has("standard_attack")
	return fell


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
	return {"id": ATTACKS, "unit": target.id, "amount": most, "uid": leader}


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
		(_index >= 0 or not _recent.is_empty())
		and guidance
		and not _game.autoplay
		and not _screen._stage.has_node("ScoutRival")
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
	# A personal story from the same fight already describes last turn.
	# Otherwise give the latest scout its own space above our earlier meeting.
	var scout := not _recent.is_empty() and (prior != _turn - 1 or _fact.is_empty())
	var history := prior > 0 and (not scout or not _fact.is_empty())
	_header(seat, scout)
	var height := HEADER
	if scout:
		height += _show_recent()
	_divider = height - 6 if scout and history else 0
	if history:
		var outcome := str(_flow.outcomes.get(prior, ""))
		var result := "Turn %d" % prior
		_line(result if outcome.is_empty() else result + " · " + outcome, height, GlassUi.MUTED)
		height += RESULT
		if not _fact.is_empty():
			_show_fact(height + 6)
			height += EXTRA
	if prior > 0:
		var action := "Review turn %d" if history else "Review our fight · Turn %d"
		var link := GlassUi.title(self, action % prior, 192, height + 10, 23, GOLD)
		var clock := L1ColumnArt.icon(L1ColumnArt.HISTORY, GOLD, 30, 2)
		clock.position = Vector2(link.position.x - 38, height + 10)
		add_child(clock)
		height += REVIEW
	mouse_filter = MOUSE_FILTER_STOP if prior > 0 else MOUSE_FILTER_IGNORE
	position.y += (size.y - height) * 0.5
	size.y = height
	for child: Control in get_children():
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_highlight(false)


func _header(seat: int, scout: bool) -> void:
	GlassUi.portrait(self, _flow.portrait_of(seat), Vector2(22, 9), 66, false)
	var swords := L1ColumnArt.icon(RecruitColumns.SWORDS, COPPER, 28, 2.3)
	swords.position = Vector2(104, 9)
	add_child(swords)
	GlassUi.text_at(self, "Up next" if scout else "Rematch", Vector2(136, 8), 23, COPPER)
	var title := GlassUi.text_at(self, _flow.name_of(seat), Vector2(106, 38), 27)
	while title.size.x > 232 and title.font_px > 19:
		title.font_px -= 1
		title.refresh()


func _show_recent() -> int:
	var card: Dictionary = _recent.card
	var unit := _flow.content.library.get_card(StringName(str(card.id)))
	_line("Last turn · %s" % _recent.line, HEADER, Color("e0d3bc"), 23, true)
	var fighter := "%d/%d %s" % [card.attack, card.health, unit.name.get_slice(",", 0)]
	_line(fighter, HEADER + 28, GOLD, 26)
	if _recent.detail:
		_line(str(_recent.detail), HEADER + 64, Color("f9eed9"), 24, true)
	var span := 106 if _recent.detail else 76
	if _recent.has("fury") and _count >= 0:
		var fury: Dictionary = _recent.fury
		var y := HEADER + span - 10
		_line("Outnumbered %d to %d." % [fury.count, fury.against], y, COPPER, 24, true)
		_line(
			"Fury gave +%d Attack instead of +%d." % [fury.gain, fury.base],
			y + 30,
			Color("f9eed9"),
			23,
			true
		)
		_line("Your count now · %d" % _count, y + 64, GOLD)
		span += 96
	return span


func _show_fact(top: int) -> void:
	var id: StringName = _fact.id
	if id == FELL:
		var unit := _flow.content.library.get_card(StringName(str(_fact.unit)))
		_line("Your %d-Attack %s" % [_fact.amount, _short(unit.name)], top, GOLD)
		_line("fell before its first attack.", top + 30, GlassUi.MUTED)
		return
	if id == ATTACKS:
		var unit := _flow.content.library.get_card(StringName(str(_fact.unit)))
		_line("%d of your attacks" % _fact.amount, top, GlassUi.MUTED)
		_line("hit %s." % unit.name.get_slice(",", 0), top + 30, GOLD)
		return
	var badge := Choice.badge(id)
	badge.position = Vector2(20, top - 3)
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
	var nameplate := GlassUi.text_at(self, subject, Vector2(106, top), 23, Choice.Art.tint(id))
	while nameplate.size.x > 232 and nameplate.font_px > 18:
		nameplate.font_px -= 1
		nameplate.refresh()
	if nameplate.size.x > 232:
		nameplate.family = "body"
		nameplate.font_px = 17
		nameplate.refresh()
	var effect := GlassUi.text_at(self, words, Vector2(106, top + 30), 23)
	effect.family = "body"
	effect.weight = 500
	effect.refresh()


static func _short(title: String) -> String:
	return title.trim_prefix("The ").get_slice(",", 0)


## Use the very same fact as the shop. No mark on other turns, later arrivals,
## or a namesake on either board. The card's normal hover is still available.
func mark_review(screen: FightScreen, turn: int) -> void:
	var old := screen._stage.get_node_or_null("Footnote")
	if old != null:
		screen._stage.remove_child(old)
		old.queue_free()
	if (
		not guidance
		or _index < 0
		or _game._past_boards[_index]["turn"] != turn
		or _fact.get("id") not in [ATTACKS, FELL]
	):
		return
	var own: bool = _fact.id == FELL
	var side := CoreUtil.to_int(screen.state.you_side)
	if not own:
		side = 1 - side
	for card: Variant in screen.state.boards[side]:
		if not card is Dictionary or card.uid != _fact.uid or card.id != _fact.unit:
			continue
		if not own and "taunt" not in card.keywords:
			return
		var title := ("Your " if own else "Their ") + _short(str(card.name))
		var detail := (
			"fell before its first attack." if own else "took %d of your attacks." % _fact.amount
		)
		var at := screen.unit_xy(side, CoreUtil.to_int(card.slot)) + screen.card_box() * 0.5
		screen._stage.add_child(Footnote.new(screen, at, title, detail))
		return


func _line(words: String, y: int, colour: Color, px := 23, body := false) -> void:
	var label := GlassUi.text_at(self, words, Vector2(0, y), px, colour)
	if body:
		label.family = "body"
		label.weight = 700
		label.refresh()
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
	if _index < 0 or click == null or click.button_index != MOUSE_BUTTON_LEFT:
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
	if _divider:
		draw_line(Vector2(14, _divider), Vector2(334, _divider), Color("645240"), 2)
	if _index >= 0:
		var top := size.y - REVIEW
		var button := PackedVector2Array([Vector2(0, top), Vector2(348, top)])
		button.append_array(border.slice(4))
		draw_colored_polygon(button, Color("694635") if _lit else Color("403127"))
		draw_line(Vector2(1, top), Vector2(347, top), Color("926d49"), 2)
	border.append(border[0])
	draw_polyline(border, Color("0e0d0a"), 7, true)
	draw_polyline(border, GOLD if _lit else Color("927251"), 2, true)
