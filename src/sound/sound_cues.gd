class_name SoundCues
extends RefCounted
## Turns a fight screen step into the cues it sounds, by the rules in assets/audio/cues.json.
## It reads only the steps the screen shows, never the rules core, so sound can't change a fight.
## Each cue asked for is {cue, delay_s, gain_db}; SoundPlayer picks the take and plays it.


## Ignore missed starts and attackers whose target died before they could strike.
static func audible_lift(
	attack: Dictionary, plan: FightTimeline, due: int, clock: float, speed: float
) -> bool:
	var lift: int = CoreUtil.to_int(attack["lift"])
	if CoreUtil.to_int(attack["launch"]) < 0 or clock >= lift + FightTimeline.LIFT:
		return false
	return lift_fits(lift, speed * plan.speed_at(lift), plan.cues, due)


## At the faster replay setting let the impacts carry the rhythm. Else the card can rustle
## if its lift is clear of the cues on either side by at least 150 ms (nine frames at 60 Hz).
static func lift_fits(lift: int, rate: float, cues: Array[Dictionary], due: int) -> bool:
	if rate <= 0.0 or rate > 1.5:
		return false
	for i: int in [due - 1, due]:
		if i >= 0 and i < cues.size() and absi(CoreUtil.to_int(cues[i]["frame"]) - lift) < 9 * rate:
			return false
	return true


## Give the exchange priority over an ability on nearly the same frame. Multiple falls in
## quick succession sound like one break with quieter debris. Work in the fight's clock so
## playback speed and where a drawn frame happened to land don't change priorities.
static func accent_gain(cues: Array[Dictionary], at: int, speed: float) -> float:
	var cue: Dictionary = cues[at]
	var rate: float = speed * _num(cue.get("speed", 1.0))
	var frame: int = CoreUtil.to_int(cue["frame"])
	match str(cue["kind"]):
		"trigger":
			for i: int in [at - 1, at + 1]:
				if i < 0 or i >= cues.size():
					continue
				var gap: int = absi(CoreUtil.to_int(cues[i]["frame"]) - frame)
				if gap <= 4 * rate and cues[i]["kind"] != "trigger":
					return -INF
				# A pluck already tells us the ability landed. Leave space for it.
				if i > at and gap <= 14 * rate and _ability_follows(cues[i]):
					return -INF
		"death":
			for i: int in range(at - 1, -1, -1):
				if frame - CoreUtil.to_int(cues[i]["frame"]) >= 13 * rate:
					break
				if cues[i]["kind"] == "death":
					return -6.0
	return 0.0


static func _ability_follows(cue: Dictionary) -> bool:
	for splash: Dictionary in CoreUtil.to_array(cue.get("splashes", [])):
		if CoreUtil.to_bool(splash.get("ability", false)):
			return true
	return false


## The cues of one FightReplay step ({state, hold, kind}); before is the step shown just before it
## ({} for the first), to tell which units died. table: cues.json as parsed.
static func for_fight_step(
	step: Dictionary, table: Dictionary, before: Dictionary = {}
) -> Array[Dictionary]:
	var state: Dictionary = CoreUtil.to_dict(step.get("state", {}))
	var moment: Dictionary = CoreUtil.to_dict(state.get("moment", {}))
	match str(step.get("kind", "")):
		"splash":
			return _hits(moment, table)
		"death":
			return _deaths(_dead(before, state), table)
		"summon":
			return [_cue("fight.summon", 0.0, 0.0)]
		"trigger":
			return [_cue("fight.trigger", 0.0, 0.0)]
	var out: Array[Dictionary] = []
	var shown: Dictionary = CoreUtil.to_dict(
		CoreUtil.to_dict(before.get("state", {})).get("moment", {})
	)
	if moment.has("result") and not shown.has("result"):
		var winner: int = CoreUtil.to_int(CoreUtil.to_dict(moment["result"]).get("winner", -1))
		var cue: String = "fight.tie"
		if winner >= 0:
			cue = (
				"fight.win" if winner == CoreUtil.to_int(state.get("you_side", 0)) else "fight.lose"
			)
		out.append(_cue(cue, 0.0, 0.0))
	return out


## The cues of one moment of a fight's schedule (FightTimeline cues), by the same rules as the
## steps': {kind: "hit", splashes} (the bursts showing on one frame), {kind: "death", count} (the
## units starting to fall on one frame), {kind: "summon"}, {kind: "trigger"} (a source pulses),
## {kind: "result", winner, you_side}. A cue's speed (FightTimeline's FAST, 1 when absent) speeds
## up its own staggers with the fight.
static func for_fight_cue(cue: Dictionary, table: Dictionary) -> Array[Dictionary]:
	var asked: Array[Dictionary] = _cue_of(cue, table)
	var speed: float = maxf(_num(cue.get("speed", 1.0)), 0.01)
	if not is_equal_approx(speed, 1.0):
		for each: Dictionary in asked:
			each["delay_s"] = _num(each["delay_s"]) / speed
	return asked


static func _cue_of(cue: Dictionary, table: Dictionary) -> Array[Dictionary]:
	match str(cue.get("kind", "")):
		"hit":
			return _hits({"splashes": cue.get("splashes", [])}, table)
		"death":
			return _deaths(CoreUtil.to_int(cue.get("count", 0)), table)
		"summon":
			return [_cue("fight.summon", 0.0, 0.0)]
		"trigger":
			return [_cue("fight.trigger", 0.0, 0.0)]
		"result":
			var winner: int = CoreUtil.to_int(cue.get("winner", -1))
			var named: String = "fight.tie"
			if winner >= 0:
				named = (
					"fight.win"
					if winner == CoreUtil.to_int(cue.get("you_side", 0))
					else "fight.lose"
				)
			return [_cue(named, 0.0, 0.0)]
	var none: Array[Dictionary] = []
	return none


static func _hits(moment: Dictionary, table: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var hits: Array[Dictionary] = []
	var blocked: int = 0
	for value: Variant in CoreUtil.to_array(moment.get("splashes", [])):
		var splash: Dictionary = CoreUtil.to_dict(value)
		if CoreUtil.to_bool(splash.get("blocked", false)):
			blocked += 1
		else:
			hits.append(splash)
	# heaviest first; a destroy (no number) outranks any hit
	hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _rank(a) > _rank(b))
	var rules: Dictionary = CoreUtil.to_dict(table.get("simultaneous_hits", {}))
	var weights: Dictionary = CoreUtil.to_dict(table.get("hit_weights", {}))
	var cleave_min: int = CoreUtil.to_int(rules.get("cleave_min_hits", 3))
	if hits.size() >= cleave_min:
		var staggers: Array = CoreUtil.to_array(rules.get("cleave_staggers_s", [0.0]))
		var gains: Array = CoreUtil.to_array(rules.get("cleave_gains_db", [0.0]))
		var played: int = mini(
			hits.size(), mini(CoreUtil.to_int(rules.get("cleave_max_played", 3)), staggers.size())
		)
		for i: int in played:
			out.append(_strike(hits[i], weights, _num(staggers[i]), _gain(gains, i)))
		return out
	if not hits.is_empty():
		# one or two normal hits: the heaviest once (two at once sounded like a flam)
		var strike := _strike(hits[0], weights, 0.0, 0.0)
		if hits.size() == 2 and blocked == 0:
			_contact(strike, hits[0], hits[1])
		out.append(strike)
		if blocked > 0:
			var stagger: float = _num(rules.get("blocked_companion_stagger_s", 0.015))
			out.append(
				_cue("fight.hit.blocked", stagger, _num(rules.get("blocked_companion_db", -3.0)))
			)
		return out
	if blocked > 0:
		out.append(_cue("fight.hit.blocked", 0.0, 0.0))
	return out


## In an exchange, "taken" is the damage received by the lunging card. A lighter attacker
## bounces off the edge. Locate the contact on the defender, even when it hits back harder.
static func _contact(strike: Dictionary, first: Dictionary, second: Dictionary) -> void:
	var recoil := CoreUtil.to_bool(first.get("taken", false))
	if recoil == CoreUtil.to_bool(second.get("taken", false)):
		return
	if (
		CoreUtil.to_bool(first.get("ability", false))
		or CoreUtil.to_bool(second.get("ability", false))
	):
		return
	var target := second if recoil else first
	var dealt := CoreUtil.to_int(target.get("amount", 0))
	var taken := CoreUtil.to_int((first if recoil else second).get("amount", 0))
	if mini(dealt, taken) <= 0:
		return
	var glancing := dealt <= 4 and dealt * 2 < taken
	strike["slot"] = target.get("slot", -1)
	strike["surface"] = "face" if dealt >= taken else ("rim" if glancing else "edge")
	# A smaller piece makes a shorter, higher knock. Keep heavy landings at full weight.
	if strike["cue"] == "fight.hit.light":
		strike["semitones"] = 2.5 - 0.25 * dealt
		strike["gain_db"] = -2.0 + 0.4 * dealt
	elif strike["cue"] == "fight.hit.medium":
		var body := clampf((dealt + taken - 16) * 0.18, -1.0, 0.5)
		strike["gain_db"] = body + (0.25 if dealt >= taken else -0.75)
		var note := (7 - dealt) * 0.25 + (0.75 if dealt < taken else 0.0)
		strike["semitones"] = clampf(note, -1.25, 1.25)


## How many units of the step before are gone from this one's boards.
static func _dead(before: Dictionary, state: Dictionary) -> int:
	var now: Dictionary = _uids(state)
	var count: int = 0
	for uid: int in _uids(CoreUtil.to_dict(before.get("state", {}))):
		if not now.has(uid):
			count += 1
	return count


static func _uids(state: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for row: Variant in CoreUtil.to_array(state.get("boards", [])):
		for unit: Variant in CoreUtil.to_array(row):
			if unit is Dictionary:
				out[CoreUtil.to_int(CoreUtil.to_dict(unit).get("uid", -1))] = true
	return out


## One death plays once; more in one pass play a few staggered takes, never a pile.
static func _deaths(count: int, table: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if count <= 0:
		return out
	var rules: Dictionary = CoreUtil.to_dict(table.get("simultaneous_deaths", {}))
	var staggers: Array = CoreUtil.to_array(rules.get("staggers_s", [0.0]))
	var gains: Array = CoreUtil.to_array(rules.get("gains_db", [0.0]))
	var played: int = mini(
		count, mini(CoreUtil.to_int(rules.get("max_played_per_step", 2)), staggers.size())
	)
	for i: int in played:
		out.append(_cue("fight.death", _num(staggers[i]), _gain(gains, i)))
	return out


static func _rank(hit: Dictionary) -> int:
	var damage: int = CoreUtil.to_int(hit.get("amount", 0))
	return 1 << 30 if damage <= 0 else damage


## A pulse of damage between attacks plucks a string. Use this particular hit's damage,
## even when the number on the card is a running total. Leave destroys and blocks distinct.
static func _strike(hit: Dictionary, weights: Dictionary, delay: float, gain: float) -> Dictionary:
	var damage: int = CoreUtil.to_int(hit.get("amount", 0))
	if damage > 0 and CoreUtil.to_bool(hit.get("ability", false)):
		var bite: float = clampf((damage - 3) * 1.5, -3.0, 3.0)
		return _cue("fight.ability", delay, gain + bite)
	return _cue(hit_cue(damage, weights), delay, gain)


## The hit cue for damage dealt. A destroy (a splash with no number) has its own cue.
static func hit_cue(damage: int, weights: Dictionary) -> String:
	if damage <= 0:
		return str(weights.get("destroy_cue", "fight.hit.heavy"))
	if damage <= CoreUtil.to_int(weights.get("light_max_damage", 4)):
		return "fight.hit.light"
	if damage <= CoreUtil.to_int(weights.get("medium_max_damage", 13)):
		return "fight.hit.medium"
	return "fight.hit.heavy"


static func _cue(cue: String, delay_s: float, gain_db: float) -> Dictionary:
	return {"cue": cue, "delay_s": delay_s, "gain_db": gain_db}


static func _gain(gains: Array, i: int) -> float:
	return _num(gains[i]) if i < gains.size() else 0.0


static func _num(value: Variant) -> float:
	if value is float:
		return value
	if value is int:
		return float(CoreUtil.to_int(value))
	return 0.0
