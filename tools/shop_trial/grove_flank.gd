extends RefCounted
## A second turn 7 for the field with both returning fighters and reserves.

const Practice := preload("res://tools/shop_trial/practice_flow.gd")
const Steps := preload("res://tools/shop_trial/grove_challenge_steps.gd")
const SEED := 183
const LEAD := "After 2 refreshes, buy Squadron Leader. Drag it from your hand to the back left."
const HEIR := "Refresh once. Buy Sword-heir. Drag it from your hand to the back left."

var _actions := -1
var _spent := 0


## Sales earn gold without undoing a purchase. Count only actual shop charges.
static func spent(session: GameSession, turn: int) -> int:
	var total := 0
	for event: Dictionary in session.events:
		if event.round != turn or event.get("player", -1) != GameFlow.HUMAN:
			continue
		if event.type == "buy":
			total += CoreUtil.to_int(event.price)
		elif event.type in ["refresh", "upgrade", "ability"]:
			total += CoreUtil.to_int(event.cost)
	return total


func current(flow: Practice, hint: bool) -> Dictionary:
	if _actions != flow.turns[-1].size():
		_actions = flow.turns[-1].size()
		_spent = spent(flow.session, flow.session.round_number)
	var title := "Past the Guard"
	if _spent > 6:
		title = "Spent %d gold" % _spent
	elif _spent > 0:
		title = "Spent %d of 6 gold" % _spent
	if hint:
		return Steps.page(
			title,
			LEAD,
			"Watch your left Hedge Lancer. Replay with Heath Adder in the front left instead."
		)
	if _spent > 6:
		return Steps.page(
			title, "Go for the win. Click the swords to fight.", "Try for 6 gold on a replay."
		)
	return Steps.page(
		title,
		(
			"Can you win for 6 gold or less? Count refreshes too."
			if _spent == 0
			else "Can you get past both Guards?"
		),
		"Who should lead your attack? Watch who they hit first."
	)


static func report(flow: Practice, turn: int) -> Dictionary:
	var result := {
		"outcome": flow.outcomes[turn],
		"seen": "Replay to try another formation, or keep playing.",
		"next": "Can you strike the back row first?",
		"tip": LEAD,
	}
	for fight: Dictionary in flow.session.fights:
		var seats: Array = fight.players
		if fight.round != turn or GameFlow.HUMAN not in seats:
			continue
		if fight.damage > 0 and fight.loser != GameFlow.HUMAN:
			result.next = "A win! Can you find another way?"
		var events: Array = fight.events
		_recall(result, events, seats.find(GameFlow.HUMAN))
		break
	return result


## Follow the actual units. Two Sentries can return and two Lancers can attack.
static func _recall(result: Dictionary, events: Array, side: int) -> void:
	var starters := {}
	for board: Array in events[0].boards:
		for unit: Dictionary in board:
			starters[unit.uid] = unit.id
	var slain := {}
	var heir_attack := 0
	var returns := 0
	var first := {}
	for event: Dictionary in events:
		match event.type:
			"attack":
				if event.side == side and first.is_empty():
					first = event
			"damage":
				if (
					event.side != side
					and event.from_attack
					and event.slot >= 4
					and first.get("uid") == event.source_uid
					and first.get("target_uid") == event.uid
					and starters.get(event.source_uid) == "hedge-lancer"
					and starters.get(event.uid) == "fencing-master"
				):
					result.seen = (
						"Hedge Lancer hit Fencing Master in the back for %d." % event.amount
					)
					result.next = "Can you win with just 1 refresh?"
					result.tip = HEIR
					return
			"death":
				if event.side != side and starters.get(event.killer_uid) == "heath-adder":
					slain[event.uid] = true
			"return":
				if event.side != side and event.id == "husk-sentry":
					returns += 1
					if slain.has(event.from_uid):
						result.seen = (
							"Heath Adder killed a Sentry. It came back with %d Health."
							% event.health
						)
						return
			"buff":
				if event.side == side and starters.get(event.uid) == "sword-heir":
					heir_attack = maxi(heir_attack, CoreUtil.to_int(event.attack))
	if heir_attack > 0:
		result.seen = "Sword-heir reached %d Attack." % heir_attack
	elif returns == 2:
		result.seen = "Both Husk Sentries came back."
