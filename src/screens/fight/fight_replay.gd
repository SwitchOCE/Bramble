class_name FightReplay
extends RefCounted
## Turns the rules core's fight log (src/core/README.md, "Fight log") into the fight screen's
## steps: each a whole view state with its moment, and how long it is held. It reads only the
## log; it decides nothing. The game plays the schedule (schedule(), FightTimeline): when each
## step shows and how every card moves. The steps and holds below are the board views that
## schedule is made from (and the fixture's `today` playback, tests/screens/feel/fight_compare):
##   combat_start: both boards whole
##   trigger: the unit that acts glows and lifts in place; what it does follows, still glowing
##   attack: the attacker winds up and lunges into its target (FightTimeline in the game); the
##     damage events of one hit share a step, each splashing on its unit. An attack that friends
##     pile on (mark_pile_ons) waits: the attacker winds up at home, each piler jabs out as its hit
##     shows and holds there, then the attacker lunges for the exchange (one more lunge step)
##   destroy: a splash with no number on the unit
##   death: the units of one pass leave their slots together, which stay empty (8.3.4)
##   summon, reserve, return: the unit appears in its slot, with the changes that follow it at
##     once, including the actual Renown on starters and reservists (rulebook 11.7.6). Stats
##     events carry later changes to that amount.
##   buff, stats, keyword, counter, uses, status, slot, effect: the numbers or pills change; the
##     changes of one moment (several in a row) share a step. A unit view's `totals` give each
##     numbered mechanic's shown number (`amounts`); an effect (a Fury given mid-fight) adds to it
##   prevented: a hit that did nothing (a shield, an attack that takes no damage): a splash with
##     `blocked`, which the screen draws with a 0
##   player_counter, heap_add, heap_remove: your counter plates follow (a Seed going into the
##     Compost); the other side's are not shown
##   combat_end: the result, the loser's damage taken off their Health
## A step that would look exactly like the one before is not made. Any event naming a placed uid
## resyncs that unit from the fields it carries (attack, health, max_health, Renown, keywords,
## counters, uses, golden), so new event types can also update the numbers. Unknown events never
## fail.

const HOLD_START: float = 0.7
const HOLD_HOME: float = 0.14
const HOLD_LUNGE: float = 0.22
const HOLD_SPLASH: float = 0.55
const HOLD_TRIGGER: float = 0.3
const HOLD_DEATH: float = 0.3
const HOLD_SUMMON: float = 0.35
const HOLD_CHANGE: float = 0.3
const HOLD_END: float = 1.5
const SLOTS: int = 7
## Unit fields an event may carry that the screen shows.
const SYNCED: Array[String] = ["attack", "health", "max_health", "keywords", "renown", "golden"]
## Events that change what a unit shows; several in a row are one moment and share a step.
const CHANGES: Array[String] = [
	"buff",
	"stats",
	"keyword",
	"counter",
	"uses",
	"status",
	"slot",
	"effect",
	"player_counter",
	"heap_add",
	"heap_remove",
]

## [{state, hold, kind}], in order. Once schedule() has run, the schedule's steps
## ({state, hold, kind, frame, speed}; FightTimeline) in their place.
var steps: Array[Dictionary] = []
## The boards after the last event: [side 0, side 1], 7 entries each.
var boards: Array = [[], []]
## The log as applied, and the view state after each event of it (views[i]: the board once event
## i has happened, as the last step shows it), for the schedule.
var played: Array = []
var views: Array = []
## The fight's schedule (FightTimeline), once schedule() has made it.
var plan: FightTimeline
## The loss's parts from GameFlow._loss_parts: {big (rulebook 10.1.2), base}. The
## result carries big and base, for the portrait strike's two landings on a big loss (FightStrike).
var loss: Dictionary = {}

var _base: Dictionary
## The base as given, before the log changed it (schedule() replays a reordered log from it).
var _given: Dictionary = {}
var _catalog: Dictionary
## What the loser takes, as apply was given it.
var _damage: int = -1
var _moment: Dictionary = {}
## uid -> [side, slot]
var _where: Dictionary = {}
## uid -> the unit as it was when it died, for a return
var _gone: Dictionary = {}


## base: the view state around the fight (hero, opponent, you_side, slots...); its boards are
## replaced by the log's. catalog: card id -> {name, tier, art, text, health} for what the log
## does not carry. damage: what the loser takes, from GameSession's fight entry (-1 for none);
## parts: the entry's `loss` ({big, base}: GameFlow._loss_parts).
static func build(
	base: Dictionary, events: Array, catalog: Dictionary, damage: int = -1, parts: Dictionary = {}
) -> FightReplay:
	var replay: FightReplay = FightReplay.start(base, catalog)
	replay.loss = parts
	for value: Variant in mark_pile_ons(events):
		if value is Dictionary:
			var event: Dictionary = value
			replay.apply(event, damage)
	return replay


## The log with each attack that friends pile on marked `piled`, for apply to show the pile-on
## landing first. build does this; call it before feeding apply one event at a time.
static func mark_pile_ons(events: Array) -> Array:
	var out: Array = events.duplicate()
	for i: int in out.size():
		if not out[i] is Dictionary:
			continue
		var event: Dictionary = out[i]
		if str(event.get("type", "")) == "attack" and _piled(out, i):
			var marked: Dictionary = event.duplicate()
			marked["piled"] = true
			out[i] = marked
	return out


## Whether a friend hits the target (a pile-on) after the attack at `at` and before its exchange.
static func _piled(events: Array, at: int) -> bool:
	var attack: Dictionary = events[at]
	var attacker: int = _i(attack.get("uid", -1))
	for j: int in range(at + 1, events.size()):
		if not events[j] is Dictionary:
			continue
		var event: Dictionary = events[j]
		var kind: String = str(event.get("type", ""))
		if kind in ["attack", "death", "pass", "combat_end"]:
			return false
		if kind == "hit" and _i(event.get("uid", -1)) != attacker:
			return true
		if _b(event.get("from_attack", false)):
			return false
	return false


## An empty replay, for feeding events one at a time with apply.
static func start(base: Dictionary, catalog: Dictionary) -> FightReplay:
	var replay: FightReplay = FightReplay.new()
	replay._base = base
	replay._given = base.duplicate(true)
	replay._catalog = catalog
	for i: int in 2:
		var row: Array = []
		row.resize(SLOTS)
		replay.boards[i] = row
	return replay


## The board of one side after the fight as [{slot, uid, attack, health}], for checking against
## the core's result.
func summary(side: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var row: Array = boards[side]
	for slot: int in row.size():
		if row[slot] is Dictionary:
			var unit: Dictionary = row[slot]
			(
				out
				. append(
					{
						"slot": slot,
						"uid": _i(unit.get("uid", -1)),
						"attack": _i(unit.get("attack", 0)),
						"health": _i(unit.get("health", 0)),
					}
				)
			)
	return out


## The fight's schedule from the log: frame by frame, what shows and how every card moves
## (FightTimeline). Its steps replace the replay's. place: (side, slot) -> where a unit stands
## (FightScreen.unit_xy; FightScreen.schedule makes one). Deaths at once are shown one after
## another (FightOrder, CB8 c): the log is played again in that order first, so every view is
## true to the order it shows; the boards at the end are the same.
func schedule(place: Callable) -> void:
	var ordered: Array = FightOrder.staggered(played)
	if FightOrder.has_stagger(ordered):
		var again: FightReplay = FightReplay.start(_given.duplicate(true), _catalog)
		again.loss = loss
		for value: Variant in ordered:
			var event: Dictionary = value
			again.apply(event, _damage)
		played = again.played
		views = again.views
		boards = again.boards
		_base = again._base
		_moment = again._moment
		_where = again._where
		_gone = again._gone
	plan = FightTimeline.new()
	plan.build(played, views, place)
	steps.assign(plan.steps)


## Takes one event of the log: updates the boards and makes the step it shows, if any.
func apply(event: Dictionary, damage: int = -1) -> void:
	_damage = damage
	_apply(event, damage)
	played.append(event)
	var view: Dictionary = {}
	if not steps.is_empty():
		var last: Dictionary = steps[steps.size() - 1]
		var shown: Dictionary = last["state"]
		view = shown.duplicate(true)
	views.append(view)


func _apply(event: Dictionary, damage: int) -> void:
	var kind: String = str(event.get("type", ""))
	if kind != "damage" and kind != "destroy":
		_moment.erase("splashes")
	if kind in ["death", "summon", "return", "pass", "combat_end", "combat_start", "attack"]:
		_moment.erase("joins")
	if kind in ["death", "summon", "return", "pass", "combat_end", "combat_start"]:
		_moment.erase("lunge")
	if kind in ["attack", "death", "pass", "combat_end", "combat_start"]:
		_moment.erase("trigger")
	match kind:
		"combat_start":
			# how many each side is outnumbered by, fixed for the fight (the screen marks it)
			var outnumbered: Array = _list(event.get("outnumbered_by", []))
			if outnumbered.size() == 2:
				_base["outnumbered"] = [_i(outnumbered[0]), _i(outnumbered[1])]
			var first: Array = event.get("boards", [[], []])
			for side: int in mini(2, first.size()):
				var listed: Array = first[side]
				for item: Variant in listed:
					if item is Dictionary:
						var view: Dictionary = item
						var starter: Dictionary = _unit_view(view, side)
						starter["renowned"] = true
						_place(starter)
			_push(HOLD_START)
		"trigger":
			var at: Array = _locate(event)
			if at.is_empty():
				return
			_moment["trigger"] = {"side": at[0], "slot": at[1]}
			_push(HOLD_TRIGGER, "trigger")
		"attack":
			if _moment.has("lunge"):
				_moment.erase("lunge")
				_push(HOLD_HOME)
			_moment["lunge"] = {
				"side": _i(event["side"]),
				"slot": _i(event["slot"]),
				"target_side": _i(event["target_side"]),
				"target_slot": _i(event["target_slot"]),
			}
			# A friend piles on first: the attacker winds up at home and lunges at the exchange.
			if _b(event.get("piled", false)):
				_moment["lunge"]["waiting"] = true
			_push(HOLD_LUNGE)
		"damage", "destroy", "prevented":
			_lunge_after_pile_on(event)
			_sync(event)
			_join(event)
			var at: Array = _locate(event)
			if not at.is_empty():
				var splashes: Array = _moment.get("splashes", [])
				var amount: int = _i(event.get("amount", 0)) if kind == "damage" else 0
				var splash: Dictionary = {"side": at[0], "slot": at[1], "amount": amount}
				if kind == "prevented":
					splash["blocked"] = true
				splashes.append(splash)
				_moment["splashes"] = splashes
			_push(HOLD_SPLASH, "splash")
		"death":
			var at: Array = _locate(event)
			if not at.is_empty():
				var uid: int = _i(event.get("uid", -1))
				_gone[uid] = _row(at[0])[at[1]]
				_row(at[0])[at[1]] = null
				_where.erase(uid)
			_push(HOLD_DEATH, "death")
		"summon", "reserve":
			# a unit new to the board: a summon (a reborn one too) or a Reserve unit stepping in;
			# only a reservist gets its slot's Renown
			var arrived: Dictionary = _unit_view(event, _i(event["side"]))
			arrived["renowned"] = kind == "reserve"
			_place(arrived)
			_push(HOLD_SUMMON, "summon")
		"return":
			_return(event)
			_push(HOLD_SUMMON, "summon")
		"keyword", "status":
			_set_keyword(event)
			_push(HOLD_CHANGE, "change")
		"counter":
			_set_counter(event)
			_push(HOLD_CHANGE, "change")
		"uses":
			# uses left a unit shows ("Privates left 2"): drawn like its counters
			var left: Dictionary = event.duplicate()
			left["value"] = event.get("left", 0)
			_set_counter(left)
			if _i(event.get("left", 0)) <= 0:
				_set_spent(event, str(event.get("key", "")))
			_push(HOLD_CHANGE, "change")
		"slot":
			_set_slot(event)
			_push(HOLD_CHANGE, "change")
		"effect":
			_add_effect(event)
			_push(HOLD_CHANGE, "change")
		"player_counter", "heap_add", "heap_remove":
			if _set_player_number(event):
				_push(HOLD_CHANGE, "change")
		"combat_end":
			_moment["result"] = {
				"winner": _i(event.get("winner", -1)),
				"damage": maxi(0, damage),
				"big": loss.get("big", false) == true,
				"base": _i(loss.get("base", -1)),
			}
			_push(HOLD_END)
			_take_damage(_i(event.get("winner", -1)), damage)
		_:
			# buff, stats and any type added later: numbers only. A unit view for a unit not on the
			# board yet (an aura's stats logged before its summon) places it quietly.
			if not _sync(event) and event.has("id") and event.has("slot") and event.has("side"):
				_place(_unit_view(event, _i(event["side"])))
			_push(HOLD_CHANGE, "change")


## Copies the fields an event carries onto its unit; true when the unit was found.
func _sync(event: Dictionary) -> bool:
	var at: Array = _locate(event)
	if at.is_empty():
		return false
	var unit: Dictionary = _row(at[0])[at[1]]
	var old_health: int = _i(unit.get("health", 0))
	var old_attack: int = _i(unit.get("attack", 0))
	for key: String in SYNCED:
		if event.has(key):
			unit[key] = event[key]
	if event.has("counters"):
		unit["counters"] = _counters(event["counters"]) + _counters(event.get("uses", {}))
	# a unit view (a stats event after an aura changed) carries its numbered mechanics whole
	if event.get("totals") is Dictionary:
		var terms: Dictionary = CardTerms.unit_terms(_list(unit.get("mechanics", [])), event)
		unit["amounts"] = terms["amounts"]
		unit["mechanics"] = terms["mechanics"]
	if str(event.get("type", "")) == "buff":
		_note_gain(unit, event, old_attack, old_health)
	# a buff to Health raises the most it can have; damage does not
	if str(event.get("type", "")) == "buff" and not event.has("max_health"):
		var gain: int = _i(unit.get("health", 0)) - old_health
		if gain > 0:
			unit["max_health"] = _i(unit.get("max_health", 0)) + gain
	# an aura or slot effect moves the most it can have with it
	if str(event.get("type", "")) == "stats" and not event.has("max_health"):
		unit["max_health"] = maxi(
			_i(unit.get("max_health", 0)) + _i(unit["health"]) - old_health, 0
		)
	return true


## A buff in the fight, for the hover: its gain added under its source's name ("Drill Sergeant
## +2/+0 this fight").
func _note_gain(unit: Dictionary, event: Dictionary, old_attack: int, old_health: int) -> void:
	var gain: Vector2i = Vector2i(
		_i(unit.get("attack", 0)) - old_attack, _i(unit.get("health", 0)) - old_health
	)
	if gain == Vector2i.ZERO:
		return
	var source: int = _i(event.get("source_uid", -1))
	var named: String = "Effects"
	if event.has("source_name"):
		named = str(event["source_name"])
	elif source == _i(unit.get("uid", -1)):
		named = "Itself"
	elif _where.has(source):
		var at: Array = _where[source]
		var giver: Dictionary = _row(at[0])[at[1]]
		named = str(giver.get("name", named))
	elif _gone.has(source):
		var gone: Dictionary = _gone[source]
		named = str(gone.get("name", named))
	var bucket := "permanent_gains" if _b(event.get("permanent", false)) else "fight_gains"
	var gains: Dictionary = unit.get(bucket, {})
	var was: Vector2i = gains.get(named, Vector2i.ZERO)
	gains[named] = was + gain
	unit[bucket] = gains


## Where a fight unit's numbers come from, for its hover: the recruit board's reasons (fight_base's
## recruit_sources, by the recruit uid it copies), then each buff this fight by its source, then
## the damage it has taken. [] when its numbers are its printed ones.
static func sources_of(unit: Dictionary) -> Array:
	var out: Array = []
	for line: Variant in unit.get("recruit_sources", []):
		out.append(str(line))
	for bucket: String in ["fight_gains", "permanent_gains"]:
		var gains: Dictionary = unit.get(bucket, {})
		var duration := "this fight" if bucket == "fight_gains" else "permanently"
		for named: Variant in gains:
			var gain: Vector2i = gains[named]
			out.append("%s %+d/%+d %s." % [named, gain.x, gain.y, duration])
	var hurt: int = _i(unit.get("max_health", 0)) - _i(unit.get("health", 0))
	if hurt > 0:
		out.append("Damage taken %d." % hurt)
	var printed: bool = (
		_i(unit.get("attack", 0)) == _i(unit.get("base_attack", -1))
		and _i(unit.get("health", 0)) == _i(unit.get("base_health", -1))
	)
	if printed:
		return []
	return out


## A unit coming back (reborn): the one that died, under its new uid, in its slot.
func _return(event: Dictionary) -> void:
	if _sync(event):
		return
	var was: Variant = _gone.get(_i(event.get("from_uid", -1)))
	if not was is Dictionary:
		return
	var gone: Dictionary = was
	var unit: Dictionary = gone.duplicate(true)
	unit["uid"] = _i(event.get("uid", -1))
	unit["renowned"] = false
	unit.erase("renown")
	unit["slot"] = _i(event.get("slot", unit.get("slot", 0)))
	unit["health"] = _i(event.get("health", 1))
	# Venomous is spent on the old life. The return log says whether the
	# new copy has it. Other limits (such as a used Root) survive a return.
	if unit.has("spent") and "venomous" in event.get("keywords", []):
		var spent: Array = unit["spent"]
		spent.erase("venomous")
	_place(unit)
	_sync(event)


func _set_keyword(event: Dictionary) -> void:
	var at: Array = _locate(event)
	if at.is_empty():
		return
	var unit: Dictionary = _row(at[0])[at[1]]
	var keywords: Array = _list(unit.get("keywords", []))
	var word: String = str(event.get("keyword", event.get("status", "")))
	if _b(event.get("on", false)):
		if not keywords.has(word):
			keywords.append(word)
	else:
		keywords.erase(word)
		# a status of one of its own mechanics going off (a Root that has returned it): used up
		if str(event.get("type", "")) == "status" and _list(unit.get("mechanics", [])).has(word):
			_set_spent(event, word)
	unit["keywords"] = keywords


## A unit's mechanic used up for the rest of this fight: its pill is dimmed.
func _set_spent(event: Dictionary, mechanic: String) -> void:
	var at: Array = _locate(event)
	if at.is_empty() or mechanic == "":
		return
	var unit: Dictionary = _row(at[0])[at[1]]
	var spent: Array = _list(unit.get("spent", []))
	if not spent.has(mechanic):
		spent.append(mechanic)
	unit["spent"] = spent


## The exchange of an attack that friends piled on: the waiting attacker lunges now, its pilers
## home, before the exchange's damage shows.
func _lunge_after_pile_on(event: Dictionary) -> void:
	var lunge: Dictionary = _moment.get("lunge", {})
	if not _b(lunge.get("waiting", false)):
		return
	var attacker: Variant = _row(_i(lunge["side"]))[_i(lunge["slot"])]
	var uid: int = -1
	if attacker is Dictionary:
		var unit: Dictionary = attacker
		uid = _i(unit.get("uid", -1))
	var source: int = _i(event.get("source_uid", -1))
	if not _b(event.get("from_attack", false)) and (uid < 0 or source != uid):
		return
	var moving: Dictionary = lunge.duplicate()
	moving.erase("waiting")
	_moment["lunge"] = moving
	_moment.erase("joins")
	_moment.erase("splashes")
	_push(HOLD_LUNGE)


## A hit during an attack from a friend of the attacker (a mouse piling on): that unit joins the
## attack, moving towards the target with the attacker.
func _join(event: Dictionary) -> void:
	var lunge: Dictionary = _moment.get("lunge", {})
	var source: int = _i(event.get("source_uid", -1))
	if lunge.is_empty() or not _where.has(source):
		return
	var at: Array = _where[source]
	if at[0] != _i(lunge["side"]) or at[1] == _i(lunge["slot"]):
		return
	var joins: Array = _moment.get("joins", [])
	var entry: Dictionary = {"side": at[0], "slot": at[1]}
	if not joins.has(entry):
		joins.append(entry)
	_moment["joins"] = joins


## A slot's lasting bonus as the fight changes it: the event's total, in the contract's shape.
func _set_slot(event: Dictionary) -> void:
	var total: Variant = event.get("total")
	if not total is Dictionary:
		return
	var side: int = _i(event.get("side", 0))
	var slot: int = _i(event.get("slot", -1))
	var all_slots: Array = _base.get("slots", [[], []])
	if side >= all_slots.size() or slot < 0 or slot >= SLOTS:
		return
	var row: Array = all_slots[side]
	while row.size() < SLOTS:
		row.append({})
	var was: Dictionary = row[slot] if row[slot] is Dictionary else {}
	var given: Dictionary = total
	var now: Dictionary = slot_entry(given)
	if was.has("label") and not now.is_empty():
		now["label"] = was["label"]
	row[slot] = now
	_base["slots"] = all_slots


## A core slot view in the contract's shape: {keywords [{id}], renown}, or {}.
static func slot_entry(view: Dictionary) -> Dictionary:
	var ids: Array = []
	var marks: Dictionary = view.get("marks", {}) if view.get("marks") is Dictionary else {}
	for key: Variant in _list(view.get("keywords", [])) + marks.keys():
		ids.append({"id": str(key)})
	var renown: int = _i(view.get("renown", 0))
	if ids.is_empty() and renown == 0:
		return {}
	var out: Dictionary = {"keywords": ids}
	if renown != 0:
		out["renown"] = renown
	return out


## A mechanic with numbers given in the fight ("+2 Fury"): the unit has it. Its shown number is
## the core's own (`totals` on the event, or on the next unit view, which _sync reads), since the
## core combines each mechanic its own way (Root's cost takes the lowest). An event with no
## totals adds its number until a view says otherwise.
func _add_effect(event: Dictionary) -> void:
	var at: Array = _locate(event)
	var mechanic: String = str(event.get("mechanic", ""))
	if at.is_empty() or mechanic == "":
		return
	var unit: Dictionary = _row(at[0])[at[1]]
	if event.get("totals") is Dictionary:
		var terms: Dictionary = CardTerms.unit_terms(
			_list(unit.get("mechanics", [])) + [mechanic], event
		)
		unit["mechanics"] = terms["mechanics"]
		unit["amounts"] = terms["amounts"]
		return
	var mechanics: Array = unit.get("mechanics", [])
	if not mechanics.has(mechanic):
		mechanics.append(mechanic)
	unit["mechanics"] = mechanics
	var params: Dictionary = event.get("params", {}) if event.get("params") is Dictionary else {}
	var added: Dictionary = CardTerms.amounts({mechanic: params})
	if added.has(mechanic):
		var amounts: Dictionary = unit.get("amounts", {})
		amounts[mechanic] = _i(amounts.get(mechanic, 0)) + _i(added[mechanic])
		unit["amounts"] = amounts


func _set_counter(event: Dictionary) -> void:
	var at: Array = _locate(event)
	if at.is_empty():
		return
	var unit: Dictionary = _row(at[0])[at[1]]
	var counters: Array = unit.get("counters", [])
	var key: String = str(event.get("key", ""))
	for value: Variant in counters:
		var counter: Dictionary = value
		if str(counter.get("id", "")) == key:
			counter["value"] = event.get("value", 0)
			return
	counters.append({"id": key, "value": event.get("value", 0)})
	unit["counters"] = counters


## Your counter or heap chip as the fight changes it (a Seed going into the Compost): its value,
## and a heap's entries. The other side's numbers are not shown. True when a chip changed.
func _set_player_number(event: Dictionary) -> bool:
	if _i(event.get("side", -1)) != _i(_base.get("you_side", 0)):
		return false
	var kind: String = str(event.get("type", ""))
	var key: String = str(event.get("key" if kind == "player_counter" else "heap", ""))
	var chips: Array = _base.get("counters", [])
	for value: Variant in chips:
		var chip: Dictionary = value if value is Dictionary else {}
		if str(chip.get("id", "")) != key:
			continue
		if kind == "player_counter":
			chip["value"] = event.get("value", 0)
			return true
		chip["value"] = _i(event.get("size", chip.get("value", 0)))
		var entries: Array = chip.get("entries", [])
		if kind == "heap_add":
			var card_id: String = str(event.get("id", ""))
			var card: Dictionary = _catalog.get(card_id, {})
			(
				entries
				. append(
					{
						"id": card_id,
						"name": str(card.get("name", card_id)),
						"tier": _i(card.get("tier", 1)),
					}
				)
			)
			var added: Dictionary = entries.back()
			added.merge(card.duplicate(true))
		else:
			for gone: Variant in _list(event.get("ids", [])):
				for k: int in entries.size():
					var entry: Dictionary = entries[k]
					if str(entry.get("id", "")) == str(gone):
						entries.remove_at(k)
						break
		chip["entries"] = entries
		return true
	return false


## The loser's Health, on their badge and in the leaderboard, after the result is shown.
func _take_damage(winner: int, damage: int) -> void:
	if winner < 0 or damage <= 0 or steps.is_empty():
		return
	var view: Dictionary = steps[steps.size() - 1]["state"]
	var players: Array = view.get("players", [])
	if winner == _i(view.get("you_side", 0)):
		var opponent: Dictionary = view.get("opponent", {})
		opponent["health"] = maxi(0, _i(opponent.get("health", 0)) - damage)
		for value: Variant in players:
			var player: Dictionary = value
			if str(player.get("name", "")) == str(opponent.get("name", "")):
				player["health"] = maxi(0, _i(player.get("health", 0)) - damage)
		return
	# a player's Health never shows below 0
	view["health"] = maxi(0, _i(view.get("health", 0)) - damage)
	for value: Variant in players:
		var player: Dictionary = value
		if _b(player.get("you", false)):
			player["health"] = maxi(0, _i(player.get("health", 0)) - damage)


## [side, slot] of the unit an event names, or [].
func _locate(event: Dictionary) -> Array:
	var uid: int = _i(event.get("uid", -1))
	if _where.has(uid):
		return _where[uid]
	return []


func _unit_view(view: Dictionary, side: int) -> Dictionary:
	var card: Dictionary = _catalog.get(str(view.get("id", "")), {})
	var unit: Dictionary = {
		"id": str(view.get("id", "")),
		"uid": _i(view.get("uid", -1)),
		"slot": _i(view.get("slot", 0)),
		"side": side,
		"name": str(card.get("name", view.get("id", ""))),
		"tier": _i(card.get("tier", 1)),
		"art": str(card.get("art", "")),
		"text": str(view.get("text", card.get("text", ""))),
		"attack": _i(view.get("attack", 0)),
		"health": _i(view.get("health", 0)),
		"keywords": _list(view.get("keywords", [])),
		"counters": _counters(view.get("counters", [])) + _counters(view.get("uses", {})),
		"golden": _b(view.get("golden", false)),
	}
	if view.has("renown"):
		unit["renown"] = _i(view["renown"])
	# what the card prints and what it was given or granted, read as the shop reads it
	var terms: Dictionary = CardTerms.unit_terms(_list(card.get("mechanics", [])), view)
	var numbers: Dictionary = terms["amounts"]
	if not numbers.is_empty():
		unit["amounts"] = numbers
	var mechanics: Array = terms["mechanics"]
	if not mechanics.is_empty():
		unit["mechanics"] = mechanics
	if card.has("reminders"):
		unit["reminders"] = _list(card["reminders"])
	var recruit_sources: Dictionary = _base.get("recruit_sources", {})
	var recruit_uid: int = _i(view.get("recruit_uid", -1))
	if recruit_sources.has(recruit_uid):
		unit["recruit_sources"] = recruit_sources[recruit_uid]
	var full: int = _i(card.get("health", 0)) * (2 if unit["golden"] else 1)
	if card.has("attack") and card.has("health"):
		# what it prints, so a number above it shows green and one below red
		unit["base_attack"] = _i(card["attack"]) * (2 if unit["golden"] else 1)
		unit["base_health"] = full
	unit["max_health"] = maxi(full, _i(unit["health"]))
	if view.has("max_health"):
		unit["max_health"] = _i(view["max_health"])
	return unit


func _place(unit: Dictionary) -> void:
	var side: int = _i(unit["side"])
	var slot: int = _i(unit["slot"])
	var row: Array = boards[side]
	if slot < 0 or slot >= row.size():
		return
	row[slot] = unit
	_where[_i(unit["uid"])] = [side, slot]


## Shows the boards and moment as they are now, held for hold. A step of the same kind as the one
## before (the hits of one attack, the deaths of one pass, the changes of one moment) is merged
## into it; a step that looks exactly like the one before is not made.
func _push(hold: float, kind: String = "") -> void:
	var view: Dictionary = _base.duplicate(true)
	view.erase("recruit_sources")
	view["boards"] = boards.duplicate(true)
	var counts: Array = _base.get("outnumbered", [0, 0])
	var rows: Array = view["boards"]
	for side: int in rows.size():
		var row: Array = rows[side]
		for value: Variant in row:
			if value is Dictionary:
				var unit: Dictionary = value
				if side < counts.size() and _i(counts[side]) > 0:
					unit["outnumbered"] = _i(counts[side])
				var lines: Array = sources_of(unit)
				if not lines.is_empty():
					unit["sources"] = lines
				unit.erase("fight_gains")
				unit.erase("permanent_gains")
	view["moment"] = _moment.duplicate(true)
	if not steps.is_empty():
		var last: Dictionary = steps[steps.size() - 1]
		if kind != "" and kind != "trigger" and str(last.get("kind", "")) == kind:
			last["state"] = view
			return
		# what a unit arriving brings with it (a Molt's +2/+2, its pill dimmed, its uses) shows
		# as it arrives: no extra wait for changes nobody watches happen one by one
		if kind == "change" and str(last.get("kind", "")) == "summon":
			last["state"] = view
			return
		var shown: Dictionary = last["state"]
		if shown == view:
			return
	steps.append({"state": view, "hold": hold, "kind": kind})


func _row(side: Variant) -> Array:
	var row: Array = boards[_i(side)]
	return row


## A unit's counters as the screens draw them: [{id, value}] (the log gives {key: value}).
static func _counters(v: Variant) -> Array:
	if v is Dictionary:
		var held: Dictionary = v
		var out: Array = []
		for key: Variant in held:
			out.append({"id": str(key), "value": held[key]})
		return out
	return _list(v)


static func _list(v: Variant) -> Array:
	var out: Array = v if v is Array else []
	return out.duplicate()


static func _i(v: Variant) -> int:
	return GlassPieces.as_int(v)


static func _b(v: Variant) -> bool:
	return GlassPieces.as_bool(v)
