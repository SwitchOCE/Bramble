extends Control
## The crossed swords already mark the next opponent. A short pause on that
## portrait recalls one card from their last completed fight.

const Practice := preload("res://src/table/practice_flow.gd")
const Choice := preload("res://src/table/grove_keepsake_view.gd")
const GuardPosts := preload("res://src/table/guard_posts.gd")
const DWELL := 0.24
const COPPER := Color("ffaf7d")
const GOLD := Color("ffe0a2")
const LEAD := Color("100f12")

var guidance := true
var _game: GameController
var _screen: RecruitScreen
var _flow: Practice
var _wait := 0.0
var _fact: Dictionary
var _hovered: Control
var _read := false


func _init(game: GameController) -> void:
	name = "LastFight"
	_game = game
	_screen = game.recruit
	_flow = game.flow as Practice
	_screen.visibility_changed.connect(_clear)
	size = Vector2(366, 206)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


## A round with missing events has no fallback. A replay of a later round,
## a bye and a retired seat's ghost cannot stand in for the named opponent.
static func last(fights: Array, turn: int, seat: int, geometry: BoardGeometry) -> Dictionary:
	if turn < 2 or seat <= GameFlow.HUMAN:
		return {}
	for fight: Dictionary in fights:
		var pair: Array = fight.players
		if fight.round != turn - 1 or pair.size() != 2 or seat not in pair:
			continue
		var events: Array = fight.get("events", [])
		if (
			Matchmaking.GHOST in pair
			or pair[0] == pair[1]
			or events.size() < 2
			or events[0].type != "combat_start"
			or events[-1].type != "combat_end"
			or events[0].players != pair
		):
			return {}
		var side := pair.find(seat)
		var board: Array = events[0].boards[side]
		var fact := _pick(board, side, events, geometry)
		if fact.is_empty():
			return {}
		fact["starters"] = board.size()
		if fact.card in board:
			var card: Dictionary = fact.card
			var fury := _fury(card, board, side, events, geometry)
			if not fury.is_empty():
				fact["fury"] = fury
		return fact
	return {}


## Count the opening board, even if the featured card arrived from hand.
static func caption(fact: Dictionary) -> String:
	return (
		"Last turn · 1 starter" if fact.starters == 1 else "Last turn · %d starters" % fact.starters
	)


## Only the named starter's first Fury gain. A changed aura, a Marshal or
## a capped gain can make the opening amount a poor explanation. In that
## case keep the ordinary scout. Never look at a seat's upcoming formation.
static func _fury(
	unit: Dictionary, board: Array, side: int, events: Array, geometry: BoardGeometry
) -> Dictionary:
	var start: Dictionary = events[0]
	var short: Array = start.get("outnumbered_by", [])
	var totals: Dictionary = unit.get("totals", {})
	var effect: Dictionary = totals.get("badger_fury", {})
	var base := CoreUtil.to_int(effect.get("fury", 0))
	if short.size() != 2 or short[side] <= 0 or base <= 0:
		return {}
	var extra := CoreUtil.to_int(short[side])
	var gained := base * (1 + extra)
	for i: int in range(1, events.size() - 1):
		var event: Dictionary = events[i]
		if event.get("side") != side or event.get("uid") != unit.uid:
			continue
		if event.type in ["stats", "buff", "death"]:
			return {}
		if event.type != "trigger" or event.get("mechanic") != "badger_fury":
			continue
		var buff: Dictionary = events[i + 1]
		if (
			buff.type != "buff"
			or buff.get("side") != side
			or buff.get("uid") != unit.uid
			or buff.get("source_uid") != unit.uid
			or buff.get("attack") != unit.attack + gained
		):
			return {}
		var count := 0
		for starter: Dictionary in board:
			if (
				geometry.is_front(CoreUtil.to_int(starter.slot))
				or "badger_squire" not in starter.keywords
			):
				count += 1
		return {"count": count, "against": count + extra, "base": base, "gain": gained}
	return {}


static func _pick(board: Array, side: int, events: Array, geometry: BoardGeometry) -> Dictionary:
	var guards: Array[Dictionary] = []
	var strongest := {}
	var front: Array[int] = []
	for unit: Dictionary in board:
		if unit.side != side:
			return {}
		if strongest.is_empty() or unit.attack > strongest.attack:
			strongest = unit
		if geometry.is_front(CoreUtil.to_int(unit.slot)):
			front.append(CoreUtil.to_int(unit.slot))
			if "taunt" in unit.keywords:
				guards.append(unit)
	if strongest.is_empty():
		return {}
	if not guards.is_empty():
		var wall := _guard(events, side, guards)
		if wall.detail == "":
			wall.detail = _returns(board, events, side)
		return wall
	var reserve := _reserve(events, side, CoreUtil.to_int(strongest.attack))
	if not reserve.is_empty():
		return reserve
	var loan := _loan(board, front, geometry)
	if not loan.is_empty():
		return loan
	var detail := _relief(events, side)
	if detail.is_empty():
		detail = _returns(board, events, side, "No Guards up front.")
	for event: Dictionary in events:
		if event.type != "attack" or event.side != side:
			continue
		for unit: Dictionary in board:
			if event.uid == unit.uid:
				return {"card": unit, "line": "Led their attack.", "detail": detail}
		break
	return {"card": strongest, "line": "Their highest Attack.", "detail": detail}


## Each new life gets a fresh combat UID. Only its first return can point
## back to a starter, even if it changes slots or shares another unit's name.
static func _returns(board: Array, events: Array, side: int, fallback := "") -> String:
	var count := _return_count(board, events, side)
	return "%d starters returned." % count if count >= 2 else fallback


static func _return_count(board: Array, events: Array, side: int) -> int:
	var starters := {}
	for unit: Dictionary in board:
		starters[unit.uid] = true
	var count := 0
	for e: Dictionary in events:
		if e.type == "return" and e.side == side and starters.erase(e.get("from_uid")):
			count += 1
	return count


## Keep the sturdiest Guard unless another one's slot drew repeated relief.
## Deaths resolve in batches. Match the fallen starter and slot, not the
## last death before a call. A return in between doesn't count as a call.
static func _guard(events: Array, side: int, guards: Array[Dictionary]) -> Dictionary:
	var words := (
		"Only Guard up front." if guards.size() == 1 else "%d Guards up front." % guards.size()
	)
	var wall := guards[0]
	for guard: Dictionary in guards:
		if guard.health > wall.health:
			wall = guard
		var fallen := false
		var calls := {}
		for e: Dictionary in events:
			if e.get("side") != side or e.get("slot") != guard.slot:
				continue
			if e.type == "death" and e.uid == guard.uid:
				fallen = true
			elif fallen and e.type == "reserve" and e.from_hand:
				calls[e.uid] = true
		if calls.size() >= 2:
			var detail := "%d reserves took its place." % calls.size()
			return {"card": guard, "line": words, "detail": detail}
	if guards.size() >= 2:
		var back := _return_count(guards, events, side)
		if back >= 2:
			var clue := (
				"Both Guards returned." if guards.size() == 2 else "%d of them returned." % back
			)
			return {"card": wall, "line": words, "detail": _relief(events, side, clue)}
	var reply := _reply(events, side, wall)
	if reply.is_empty():
		reply = _relief(events, side)
	return {"card": wall, "line": words, "detail": reply}


## A reserve in each of two slots tells us about the formation as a whole.
## Count only distinct arrivals we saw. The opening hand isn't evidence.
static func _relief(events: Array, side: int, fallback := "") -> String:
	var arrivals := {}
	var slots := {}
	for e: Dictionary in events:
		if e.type == "reserve" and e.side == side and e.from_hand and not arrivals.has(e.uid):
			arrivals[e.uid] = true
			slots[e.slot] = true
	return "%d reserves joined in." % arrivals.size() if slots.size() > 1 else fallback


## A blow from hand as strong as the strongest starter. A waiting card, a
## created Private and a returned copy never get credit for this exchange.
static func _reserve(events: Array, side: int, strongest: int) -> Dictionary:
	var arrivals := {}
	var strike := {}
	for e: Dictionary in events:
		match e.type:
			"reserve":
				if e.side == side and e.from_hand:
					arrivals[e.uid] = e
			"attack":
				strike = e
			"death", "pass", "instead_of_attack":
				strike = {}
			"damage":
				if (
					strike.is_empty()
					or not e.from_attack
					or e.side == side
					or e.amount < maxi(1, strongest)
					or not arrivals.has(e.source_uid)
				):
					continue
				var own: bool = strike.side == side
				var source: int = strike.uid if own else strike.target_uid
				var target: int = strike.target_uid if own else strike.uid
				if e.source_uid == source and e.uid == target:
					var verb := "Attacked" if own else "Hit back"
					return {
						"card": arrivals[e.source_uid],
						"line": "Came from hand.",
						"detail": "%s for %d." % [verb, e.amount]
					}
	return {}


## Both a live lender and a unit directly ahead of it were present at the opening.
static func _loan(board: Array, front: Array[int], geometry: BoardGeometry) -> Dictionary:
	for unit: Dictionary in board:
		var attack: bool = "badger_lend_attack" in unit.keywords
		if not attack and "badger_lend_health" not in unit.keywords:
			continue
		for slot: int in geometry.in_front_of(CoreUtil.to_int(unit.slot)):
			if slot in front:
				var stat := "Attack" if attack else "Health"
				return {"card": unit, "line": "In the back row.", "detail": "Lends %s." % stat}
	return {}


## Match a strike back to a landed attack on this exact starter. Damage from
## Cleave, Thorns, a namesake, a return or its own turn does not qualify.
static func _reply(events: Array, side: int, guard: Dictionary) -> String:
	var attacker := -1
	var landed := false
	var hits := 0
	var replies: Array[int] = []
	for e: Dictionary in events:
		match e.type:
			"attack":
				attacker = -1
				landed = false
				if e.side != side and e.target_side == side and e.target_uid == guard.uid:
					attacker = CoreUtil.to_int(e.uid)
			"death", "pass", "instead_of_attack":
				attacker = -1
			"damage":
				if attacker < 0 or not e.from_attack or e.amount <= 0:
					continue
				if (
					not landed
					and e.side == side
					and e.uid == guard.uid
					and e.source_uid == attacker
				):
					hits += 1
					landed = true
				elif landed and e.side != side and e.source_uid == guard.uid and e.uid == attacker:
					replies.append(CoreUtil.to_int(e.amount))
					attacker = -1
	if hits >= 3:
		return attack_count(hits)
	if replies.size() == 2:
		return "Hit back for %d, then %d." % replies
	if hits == 1 and replies.size() == 1:
		return "Hit back for %d." % replies
	return ""


static func attack_count(hits: int) -> String:
	return "Took %d attacks." % hits


func _portrait() -> Control:
	if (
		not guidance
		or _game.autoplay
		or _game.phase != GameController.Phase.RECRUIT
		or not _screen.is_visible_in_tree()
		or not _screen._tips.tip.visible
		or not is_instance_valid(_screen._tips.hot)
		or not _screen._tips.hot.name.begins_with("LeaderPortrait_")
		or _screen.is_discovering()
		or _screen.is_aiming()
		or _screen._compost != null
		or not _screen._hover_allowed()
		or _screen._triple.active()
	):
		return null
	var target := _screen.target_at(_screen._pointer, true)
	if target.get("kind") != "player" or target.node != _screen._tips.hot:
		return null
	var row: Dictionary = target.card
	if not row.get("next", false) or not row.alive or row.you:
		return null
	if not _flow.keepsake_offers().is_empty():
		var choice := _game.get_node_or_null("KeepsakeChoice") as Choice
		if choice == null or not choice.viewing_board():
			return null
	var seat := _flow.session.opponent_of(GameFlow.HUMAN)
	if seat <= 0 or row.name != _flow.name_of(seat) or row.portrait != _flow.portrait_of(seat):
		return null
	return target.node


func _clear() -> void:
	_hovered = null
	_wait = 0.0
	_read = false
	_fact = {}
	hide()


## The portrait node belongs to one drawing of the leaderboard. Each new
## shop or retry gets fresh nodes, even on the same turn against the same seat.
func _process(delta: float) -> void:
	var portrait := _portrait()
	if _hovered != portrait or (portrait == null and _read):
		_clear()
		_hovered = portrait
	if portrait == null:
		return
	_wait += delta
	if _wait < DWELL:
		return
	if not _read:
		_read = true
		var session := _flow.session
		var seat := session.opponent_of(GameFlow.HUMAN)
		_fact = last(session.fights, session.round_number, seat, session.geometry)
		if not _fact.is_empty():
			_fill()
	if _fact.is_empty():
		hide()
		return
	if not visible:
		var plate := _screen._tips.tip
		var edge := plate.position.y + (plate.get_child(0) as Control).size.y + 12
		var top := _screen.slot_xy(0).y - 11
		var bottom := _screen.slot_xy(4).y + _screen.card_box().y + 11
		position.x = roundf((L1Layout.middle().position.x + _screen.slot_xy(0).x - size.x) / 2)
		position.y = maxf(top, edge) if edge + size.y <= bottom else plate.position.y - size.y - 12
		if not _flow.keepsake_offers().is_empty():
			# Leave the medallions and the return button free.
			position.y = roundf(bottom - size.y)
		show()
	modulate.a = minf(1.0, (_wait - DWELL) / 0.1)


func _fill() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var unit: Dictionary = _fact.card
	var id := str(unit.id)
	var catalog := {id: ViewAdapter.printed_unit(_flow.content, id)}
	var replay := FightReplay.start({}, catalog)
	var shown := replay._unit_view(unit, CoreUtil.to_int(unit.side))
	var card := _screen._unit_card(shown, 178)
	card.position = Vector2(15, 14)
	add_child(card)
	GuardPosts.dress_card(card, shown, true)
	_line(caption(_fact), 20, 21, COPPER, true)
	_line(str(shown.name).get_slice(",", 0), 65, 27, GOLD)
	_line(str(_fact.line), 119 if _fact.detail else 131, 23, Color("f9eed9"), true)
	if _fact.detail:
		_line(str(_fact.detail), 150, 23, Color("f9eed9"), true)


func _line(words: String, y: int, px: int, colour: Color, body: bool = false) -> void:
	var label := GlassUi.title(self, words, 239, y, px, colour)
	if body:
		label.family = "body"
		label.weight = 500
		label.refresh()
	while label.size.x > 226 and label.font_px > 15:
		label.font_px -= 1
		label.refresh()
	label.position.x = roundf(239 - label.size.x * 0.5)


func _draw() -> void:
	var frame := PackedVector2Array(
		[
			Vector2(0, 19),
			Vector2(19, 0),
			Vector2(347, 0),
			Vector2(366, 19),
			Vector2(366, 187),
			Vector2(347, 206),
			Vector2(19, 206),
			Vector2(0, 187)
		]
	)
	draw_polygon(
		frame,
		PackedColorArray(
			[
				Color("323337"),
				Color("3c3431"),
				Color("282a30"),
				Color("212429"),
				Color("17191f"),
				Color("191a1e"),
				Color("1e1d20"),
				Color("24252a")
			]
		)
	)
	frame.append(frame[0])
	draw_polyline(frame, LEAD, 8, true)
	draw_polyline(frame, Color("a77d56"), 2, true)
	for x: int in [128, 350]:
		var at := Vector2(x, 35)
		var cut := PackedVector2Array(
			[
				at + Vector2.UP * 9,
				at + Vector2.RIGHT * 6,
				at + Vector2.DOWN * 9,
				at + Vector2.LEFT * 6
			]
		)
		draw_polygon(cut, PackedColorArray([GOLD, COPPER, Color("a6462e"), COPPER]))
		cut.append(cut[0])
		draw_polyline(cut, LEAD, 2, true)
	draw_line(Vector2(149, 109), Vector2(329, 109), Color("75563c"), 2, true)
