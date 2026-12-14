extends RefCounted
## A natural turn 7. The two Seekers are in different rows.

const Practice := preload("res://tools/shop_trial/practice_flow.gd")
const Steps := preload("res://tools/shop_trial/grove_challenge_steps.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const SEED := 192
const APPLE := &"crab-apple"
const PLAGUE := &"the-eighth-plague"
const TIP := "Try Crab-apple in the front right and The Eighth Plague in the back centre."


static func current(flow: Practice, hint: bool) -> Dictionary:
	var me := flow.human()
	if me.tier >= 5 and me.gold == 0:
		var watch := "Swapping fighters costs no gold."
		if hint and me.board[4] != null and me.board[4].def.id == &"wheat-raider":
			watch = "Try Wheat Raider in the second slot up front."
		return Steps.page("Tier 5", "Can this formation hold?", watch)
	if hint:
		return Steps.page(
			"One Bad Apple",
			"From the opening, buy both units from the fourth slot. Double-click each one.",
			TIP
		)
	if flow.turns[-1].is_empty():
		return Steps.page(
			"One Bad Apple",
			"Tier 5 costs all 19 gold. Would you spend it?",
			"Point at Crab-apple. Can you win twice and reach tier 5?"
		)
	if me.shop_units[3] == PLAGUE:
		return Steps.page(
			"One more for 6 gold",
			"What happens when Crab-apple and its Pip die?",
			"Buy The Eighth Plague now, or freeze to keep it for next turn."
		)
	for unit: Unit in me.board_units() + me.hand:
		if unit.def.id == PLAGUE:
			return Steps.page(
				"One Bad Apple",
				"How long can you keep The Eighth Plague alive?",
				"Watch how hard it hits as allies fall."
			)
	if me.tier >= 5:
		return Steps.page("Tier 5", "Can this formation hold?", "Watch how many allies fall.")
	if Trial.economy(flow.session, me).has("trail"):
		return Steps.page(
			"One Bad Apple", "Point at Crab-apple.", "A refresh loses the marked offer."
		)
	return Steps.page(
		"One Bad Apple", "Try your formation.", "Replay to bring the marked offer back."
	)


static func follow_up(flow: Practice, result: Dictionary, hint: bool) -> Dictionary:
	if result.turn == 7 and not flow.turns[-1].is_empty():
		var me := flow.human()
		var goal := "Can you win this fight too?" if result.won else "Can you win this fight?"
		if me.tier < 5:
			goal = "Can you win and reach tier 5?"
		var watch := "%d gold left. How much can you keep?" % me.gold
		if me.gold == 0:
			watch = "Swapping fighters costs no gold."
		if hint:
			watch = str(result.tip)
			if (
				(result.get("sharpen", false) and &"sp_sharpen" not in me.shop_spells)
				or (
					result.get("linked", false) and not Trial.economy(flow.session, me).has("trail")
				)
			):
				watch = "Who should strike first? You can still swap fighters."
		return Steps.page("Turn 8", goal, watch)
	return Steps.page(
		str(result.outcome), str(result.seen), str(result.tip if hint else result.next)
	)


static func report(flow: Practice, turn: int) -> Dictionary:
	var result := {
		"turn": turn,
		"won": false,
		"outcome": flow.outcomes[turn],
		"seen": "One more fight. What can you afford?",
		"next": "Try to win on tier 5, or replay from turn 7.",
		"tip": "On a replay, try the two recruits in the fourth slot.",
	}
	var wins := 0
	var gleaner := false
	for fight: Dictionary in flow.session.fights:
		var seats: Array = fight.players
		var side := seats.find(GameFlow.HUMAN)
		if side < 0 or fight.round < 7 or fight.round > turn:
			continue
		var won: bool = fight.damage > 0 and fight.loser != GameFlow.HUMAN
		if won:
			wins += 1
		var events: Array = fight.events
		if fight.round == 7:
			for unit: Dictionary in events[0].boards[side]:
				if unit.id == "gleaner":
					gleaner = true
		if fight.round != turn:
			continue
		result.won = won
		if turn == 8:
			result.seen = "You won %d of 2 fights." % wins
			if wins == 2 and flow.human().tier >= 5:
				result.seen = "Two wins and tier %d." % flow.human().tier
				result.next = "Can you win both fights for less?"
				for event: Dictionary in flow.session.events:
					if (
						event.type == "turn_end"
						and event.round == turn
						and event.player == GameFlow.HUMAN
					):
						result.next = "You kept %d gold. Can you keep more?" % event.gold
						break
			else:
				result.next = "Keep playing or replay to win both fights and reach tier 5."
			result.tip = (
				"After Gleaner, look behind Sentry on turn 8. Keep both Mice."
				if gleaner
				else "On turn 7, try Gleaner in the back centre for 4 gold."
			)
			break
		var seen := _volley(events, side)
		var me := flow.human()
		var route: Dictionary = Trial.economy(flow.session, me).get("trail", {})
		if won and me.tier < 5:
			result.next = "Can you level and win again?"
		if (
			won
			and me.tier >= 5
			and route.get("id") == "regimental-sergeant-major"
			and route.get("slot") == 1
			and me.shop_units[1] == &"needle-page"
		):
			result.seen = "You won on tier 5. Who comes after Needle Page?"
			result.next = "Can you win again?"
			result.tip = "Buy Needle Page. Where would you put Regimental Sergeant Major?"
			result["linked"] = true
		elif not seen.is_empty():
			result.seen = seen
			if &"sp_sharpen" in me.shop_spells:
				result.tip = "Try Sharpen on The Eighth Plague. Who survives one more hit?"
				result["sharpen"] = true
		elif won and gleaner:
			if route.get("id") == "parish-standard-bearer" and route.get("slot") == 0:
				result.seen = "You won with Gleaner. Who comes after Sentry?"
				result.tip = "Buy Sentry. Try the next recruit in the second slot up front."
				result["linked"] = true
		break
	return result


## The rival has a Crab-apple too. Only follow a Pip from our side.
static func _volley(events: Array, side: int) -> String:
	var pips := {}
	var pip_fell := false
	var shots := 0
	for i: int in events.size():
		var event: Dictionary = events[i]
		if event.get("side", -1) != side:
			continue
		if event.type == "summon" and event.id == "pip":
			pips[event.uid] = true
		elif event.type == "death":
			pip_fell = pips.has(event.uid)
		elif event.type == "trigger" and event.mechanic == "locust_plague":
			shots += 1
			if pip_fell and i + 1 < events.size():
				var hit: Dictionary = events[i + 1]
				if hit.type == "damage" and hit.source_uid == event.uid and not hit.from_attack:
					return "Your Pip fell. The Eighth Plague hit for %d." % hit.amount
	if shots == 0:
		return ""
	return "The Eighth Plague fired %s." % ("once" if shots == 1 else "%d times" % shots)
