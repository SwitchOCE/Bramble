extends Control
## Only look back. The next pairing identifies a seat, never a board.

const Practice := preload("res://src/table/practice_flow.gd")
const Keeps := preload("res://src/table/grove_keepsakes.gd")
const Choice := preload("res://src/table/grove_keepsake_view.gd")
const Footnote := preload("res://src/table/grove_footnote.gd")
const Glimpse := preload("res://src/table/grove_glimpse.gd")
const Results := preload("res://src/table/grove_result.gd")
const GuardPosts := preload("res://src/table/guard_posts.gd")
const COPPER := Color("f2a77e")
const GOLD := Color("ffdb91")
const IVORY := Color("f9eed9")
const CAPTION := 112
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
var _survivor: Dictionary
var _returning: Dictionary
var _count := -1
var _divider := 0
var _lit := false
var _pressed := false


## Scale a board-size card down, but keep its discs and type at reading size.
## Enlarging text from a miniature card instead would magnify 10px glyphs.
## The larger hover has room for the keyword row too.
class LastCard:
	extends GlassCard

	func _draw_stat(value: int, disc: Vector3, red: bool, pop: float, green: bool) -> void:
		disc.z /= scale.x
		var fit := minf(1.0, 3.0 / str(value).length())
		super._draw_stat(value, disc, red, pop * maxf(1.0, fit / scale.x), green)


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
	var prior := _last_against(fights, seat, turn)
	if prior > 0:
		for i: int in boards.size():
			if boards[i]["turn"] == prior:
				return i
	return -1


static func _last_against(fights: Array, seat: int, turn: int) -> int:
	if seat <= GameFlow.HUMAN:
		return 0
	var prior := 0
	for fight: Dictionary in fights:
		var pair := CoreUtil.to_array(fight.get("players"))
		if GameFlow.HUMAN not in pair or seat not in pair:
			continue
		var played := CoreUtil.to_int(fight.get("round"))
		if played < turn and played > prior:
			prior = played
	return prior


## During a shop, compare two completed openings. A change can come from a slot
## or an aura. It says nothing about the next formation or lasting gains.
static func returning_starter(session: GameSession, scout := {}) -> Dictionary:
	var seat := session.opponent_of(GameFlow.HUMAN)
	var prior := _last_against(session.fights, seat, session.round_number)
	var latest := session.round_number - 1
	if prior < 1 or prior >= latest or session.runs.has(seat):
		return {}
	var old := _opening(session, seat, prior)
	var last := _opening(session, seat, latest)
	if old.is_empty() or last.is_empty():
		return {}
	if scout.is_empty():
		scout = Glimpse.last([last.fight], latest + 1, seat, session.geometry)
	var card := CoreUtil.to_dict(scout.get("card"))
	var uid := CoreUtil.to_int(card.get("recruit_uid"))
	var starters: Dictionary = last.starters
	var earlier: Dictionary = old.starters
	var first := CoreUtil.to_dict(earlier.get(uid))
	if (
		not is_same(card, starters.get(uid))
		or first.is_empty()
		or first.id != card.id
		or first.golden != card.golden
		or (first.attack == card.attack and first.health == card.health)
	):
		return {}
	# The review can highlight another fighter with the same name. In that
	# case the player cannot tell which one's opening stats we mean.
	for other: Dictionary in earlier.values():
		if other.id == first.id and other.recruit_uid != uid:
			return {}
	return {
		"seat": seat,
		"prior": prior,
		"latest": latest,
		"id": card.id,
		"recruit_uid": uid,
		"attack": first.attack,
		"health": first.health,
		"latest_attack": card.attack,
		"latest_health": card.health
	}


## Fight-local UIDs restart and the same seat can switch sides. Only index the
## opening board, never a reserve, summon, new life or the current shop.
static func _opening(session: GameSession, seat: int, played: int) -> Dictionary:
	var fight := {}
	for record: Dictionary in session.fights:
		if record.get("round") != played or seat not in CoreUtil.to_array(record.get("players")):
			continue
		if not fight.is_empty():
			return {}
		fight = record
	var pair := CoreUtil.to_array(fight.get("players"))
	var events := CoreUtil.to_array(fight.get("events"))
	if pair.size() != 2 or pair[0] == pair[1] or pair.min() < 0 or events.size() < 2:
		return {}
	var start := CoreUtil.to_dict(events[0])
	var boards := CoreUtil.to_array(start.get("boards"))
	var end := CoreUtil.to_dict(fight.get("result")).duplicate()
	end["type"] = "combat_end"
	var winner := CoreUtil.to_int(end.get("winner"))
	if (
		start.get("type") != "combat_start"
		or start.get("players") != pair
		or boards.size() != 2
		or end != events[-1]
		or end.get("winner") not in [-1, 0, 1]
		or fight.get("loser") != (-2 if winner < 0 else pair[1 - winner])
		or CoreUtil.to_array(end.get("survivors")).size() != 2
	):
		return {}
	var side := pair.find(seat)
	var starters := {}
	for value: Variant in CoreUtil.to_array(boards[side]):
		var unit := CoreUtil.to_dict(value)
		var uid := CoreUtil.to_int(unit.get("recruit_uid"))
		if (
			uid <= 0
			or starters.has(uid)
			or not unit.get("recruit_uid") is int
			or unit.get("side") != side
			or CoreUtil.to_text(unit.get("id")).is_empty()
			or not unit.get("golden") is bool
			or not unit.get("attack") is int
			or not unit.get("health") is int
			or unit.attack < 0
			or unit.health <= 0
		):
			return {}
		starters[uid] = unit
	return {} if starters.is_empty() else {"fight": fight, "starters": starters}


func _process(_delta: float) -> void:
	var session := _flow.session
	if _turn != session.round_number:
		_turn = session.round_number
		var seat := session.opponent_of(GameFlow.HUMAN)
		_index = last_meeting(session.fights, _game._past_boards, seat, _turn)
		_recent = Glimpse.last(session.fights, _turn, seat, session.geometry)
		_fact = {}
		_survivor = {}
		_returning = {}
		_shown = -1
	if _shown != _screen.shown_count() and (_index >= 0 or not _recent.is_empty()):
		var first := _shown == -1
		_shown = _screen.shown_count()
		var seat := session.opponent_of(GameFlow.HUMAN)
		var prior := -1
		var fact := {}
		if _index >= 0:
			prior = CoreUtil.to_int(_game._past_boards[_index]["turn"])
			if first:
				_survivor = lone_survivor(_flow.content, session.fights, seat, prior)
				if not _recent.is_empty():
					_returning = returning_starter(session, _recent)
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


## The same personal encounter as the review button. Never search further
## back for a closer loss or borrow the rival's fight against another seat.
static func _meeting(fights: Array, seat: int, prior: int) -> Dictionary:
	if seat <= GameFlow.HUMAN or prior < 1:
		return {}
	for fight: Dictionary in fights:
		var pair: Array = fight["players"]
		if fight.round == prior and pair.size() == 2 and GameFlow.HUMAN in pair and seat in pair:
			return fight
	return {}


## Match the final combat UID, including a fresh life, summon or reserve.
## Reconstruct the displayed Health once per shop, only for a single survivor.
static func lone_survivor(content: GameContent, fights: Array, seat: int, prior: int) -> Dictionary:
	var fight := _meeting(fights, seat, prior)
	if fight.get("loser") != GameFlow.HUMAN:
		return {}
	var pair: Array = fight.players
	var side := pair.find(seat)
	var events := CoreUtil.to_array(fight.get("events"))
	if events.size() < 2:
		return {}
	var opening := CoreUtil.to_dict(events[0])
	var ending := CoreUtil.to_dict(events[-1])
	var result := CoreUtil.to_dict(fight.get("result"))
	var left := CoreUtil.to_array(result.get("survivors"))
	if (
		result.get("winner") != side
		or left.size() != 2
		or CoreUtil.to_array(left[side]).size() != 1
		or not CoreUtil.to_array(left[1 - side]).is_empty()
		or opening.get("type") != "combat_start"
		or opening.get("players") != pair
		or ending.get("type") != "combat_end"
		or ending.get("winner") != side
		or ending.get("survivors") != left
	):
		return {}
	var cards := Results._remaining(content, fight.duplicate(true))
	if cards.size() != 1 or cards[0].uid != left[side][0] or cards[0].health <= 0:
		return {}
	var unit := cards[0]
	return {"turn": prior, "name": unit.name, "slot": unit.slot, "health": unit.health}


## Only this encounter. An uneventful rematch replaces any earlier story.
static func recall(fights: Array, seat: int, prior: int, player: PlayerState = null) -> Dictionary:
	var fight := _meeting(fights, seat, prior)
	if fight.is_empty():
		return {}
	var pair: Array = fight.players
	var events := CoreUtil.to_array(fight.get("events", []))
	var side := pair.find(seat)
	var reward := _effect(events, side)
	var target := _target(events, side, not reward.is_empty())
	if not target.is_empty():
		return target
	if not reward.is_empty() or player == null or fight.get("loser") != GameFlow.HUMAN:
		return reward
	return _missed(events, pair.find(GameFlow.HUMAN), player)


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
	# Keep the scout alongside the survivor even on consecutive meetings.
	var alone: bool = _survivor.get("turn") == prior
	var scout := not _recent.is_empty() and (prior != _turn - 1 or _fact.is_empty() or alone)
	# Leave the full Fury, survivor and fight stories in place on a busy panel.
	var stories := int(_recent.has("fury")) + int(alone) + int(not _fact.is_empty())
	var compare: bool = (
		scout
		and stories < 2
		and _returning.get("prior") == prior
		and _returning.seat == seat
		and _returning.latest == _turn - 1
	)
	var history := prior > 0 and (not scout or not _fact.is_empty() or alone or compare)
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
		if compare:
			_show_opening(height)
			height += 40
		var repeated: bool = (
			scout
			and prior == _turn - 1
			and _fact.get("id") == ATTACKS
			and _recent.card.uid == _fact.uid
			and _recent.detail == Glimpse.attack_count(CoreUtil.to_int(_fact.amount))
		)
		# A full Fury comparison leaves room for only one personal story.
		if not _fact.is_empty() and not repeated and not (alone and scout and _recent.has("fury")):
			_show_fact(height + 6)
			height += EXTRA
		if alone:
			var front := _flow.session.geometry.is_front(CoreUtil.to_int(_survivor.slot))
			var row := "Front row" if front else "Back row"
			_line("Only %s survived." % str(_survivor.name).get_slice(",", 0), height, GOLD, 25)
			_line("%s · %d Health left" % [row, _survivor.health], height + 33, IVORY, 23, true)
			height += 74
	if prior > 0:
		var action := (
			"Review our fight · Turn %d"
			if scout and _fact.is_empty() and not compare
			else "Review turn %d"
		)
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
	var port := Vector2(CAPTION, 10) if scout else Vector2(22, 9)
	GlassUi.portrait(self, _flow.portrait_of(seat), port, 48 if scout else 66, false)
	var x := 169 if scout else 106
	var swords := L1ColumnArt.icon(RecruitColumns.SWORDS, COPPER, 23 if scout else 28, 2.3)
	swords.position = Vector2(x - 2, 8)
	add_child(swords)
	var cue := "Up next" if scout else "Rematch"
	GlassUi.text_at(self, cue, Vector2(x + swords.size.x + 2, 5), 21 if scout else 23, COPPER)
	var title := GlassUi.text_at(self, _flow.name_of(seat), Vector2(x, 0), 25 if scout else 27)
	_fit(title, size.x - x - 14)
	title.position.y = roundf((53 if scout else 63) - title.baseline())


## Use the same opening (or arrival) and printed card as the hover. Never
## rebuild a rival's board from the live session to draw the miniature.
func _window(data: Dictionary, height: int) -> String:
	var id := str(data.id)
	var catalog := {id: ViewAdapter.printed_unit(_flow.content, id)}
	var replay := FightReplay.start({}, catalog)
	var shown := replay._unit_view(data, CoreUtil.to_int(data.get("side", 0)))
	var card := LastCard.new()
	card.name = "LastCard"
	card.art = GlassPieces.art(str(shown.art))
	card.golden = shown.golden
	card.scale = Vector2.ONE * (height - 26) / card.card_height
	card.base_attack = shown.base_attack
	card.base_health = shown.base_health
	card.max_health = shown.max_health
	card.set_numbers(CoreUtil.to_int(shown.attack), CoreUtil.to_int(shown.health))
	add_child(card)
	card.position = Vector2(roundf(59 - card.get_rect().size.x * 0.5), 10)
	GuardPosts.dress_card(card, shown, true)
	return str(shown.name).get_slice(",", 0)


func _show_recent() -> int:
	var span := 106 if _recent.detail else 76
	var fighter := _window(CoreUtil.to_dict(_recent.card), HEADER + span)
	_line(Glimpse.caption(_recent), 62, COPPER, 21, true, CAPTION)
	_line(fighter, 84, GOLD, 27, false, CAPTION)
	_line(str(_recent.line), 117, IVORY, 23, true, CAPTION)
	if _recent.detail:
		_line(str(_recent.detail), 144, IVORY, 23, true, CAPTION)
	if _recent.has("fury") and _count >= 0:
		var fury: Dictionary = _recent.fury
		var y := HEADER + span - 10
		_line("Outnumbered %d to %d." % [fury.count, fury.against], y, COPPER, 24, true)
		_line(
			"Fury gave +%d Attack instead of +%d." % [fury.gain, fury.base], y + 30, IVORY, 23, true
		)
		_line("Your count now · %d" % _count, y + 64, GOLD)
		span += 96
	return span


func _show_opening(top: int) -> void:
	var unit := _flow.content.library.get_card(StringName(str(_returning.id)))
	var phrase := " started at %d/%d." % [_returning.attack, _returning.health]
	var words := unit.name.get_slice(",", 0) + phrase
	# Long names already have a dedicated line above the miniature's stat discs.
	var font := GlassPieces.body_font(700)
	if font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x > size.x - 28:
		words = "This fighter" + phrase
	_line(words, top, IVORY, 23, true)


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


func _line(words: String, y: int, colour: Color, px := 23, body := false, left := 14) -> void:
	var label := GlassUi.text_at(self, words, Vector2(0, y), px, colour)
	if body:
		label.family = "body"
		label.weight = 700
		label.refresh()
	var width := size.x - left - 14
	_fit(label, width)
	label.position.x = roundf(left + (width - label.get_rect().size.x) * 0.5)
	label.position.y += roundf((px - label.font_px) * 0.5)


## A slightly narrower title keeps the cap height of the longest names.
func _fit(label: GlassText, width: float) -> void:
	while label.size.x > width and label.font_px > 21:
		label.font_px -= 1
		label.refresh()
	label.scale.x = minf(1.0, width / maxf(1, label.size.x))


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
	var uv := PackedVector2Array()
	for point: Vector2 in border:
		uv.append(point / 512.0)
	draw_polygon(
		border,
		PackedColorArray(
			[
				Color("464441"),
				Color("454040"),
				Color("302f33"),
				Color("292b30"),
				Color("181b20"),
				Color("171a1e"),
				Color("181a1e"),
				Color("1b1d22")
			]
		),
		uv,
		GlassPieces.texture("ui/pane.jpg")
	)
	if has_node("LastCard"):
		# Let a little of the leaderboard's blue glass show through behind the fighter.
		var tint := PackedColorArray()
		for point: Vector2 in border:
			tint.append(Color(1, 1, 1, 0.26 if point.x < CAPTION else 0.0))
		draw_polygon(border, tint, uv, GlassPieces.texture("l1/l1z-quarry-slate.jpg"))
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
