extends RefCounted
## Hints follow the live shop. The debrief only describes strikes in the completed fight.

const Practice := preload("res://tools/shop_trial/practice_flow.gd")
const STUMP := &"old-stump"
const PROPHET := &"prophet-of-the-dust"
const ARMS := &"armsbearer"
const MASTER := &"master-at-arms"


static func page(title: String, action: String, watch: String) -> Dictionary:
	return {"title": title, "action": action, "watch": watch, "foot": "Esc to replay"}


static func current(flow: Practice, scouted: bool, hint: bool) -> Dictionary:
	var me := flow.human()
	var level := me.tier >= 5
	if flow.turns[-1].is_empty() and not scouted and not hint:
		return page(
			"Eight Attack",
			"Can you win and reach tier 5? Spend at most 3 gold on units.",
			"Hover over the portrait by the crossed swords. Who was guarding the front?"
		)
	match _formation(me):
		"original":
			return _lead(level, hint)
		"bought":
			return page(
				"A helping hand",
				(
					"Drag Armsbearer onto Master-at-Arms, back left."
					if hint
					else "Where can Armsbearer lend its Attack to Old Stump?"
				),
				"You need 19 gold to level. Who could you sell?"
			)
		"placed":
			return page(
				"One gold short",
				(
					"Drag Master-at-Arms from your hand into the shop. It sells for 2."
					if hint
					else "Old Stump has 8 Attack. How can you afford tier 5?"
				),
				(
					"Then click the tier button above Refresh."
					if hint
					else "Look at the unit you just benched."
				)
			)
		"ready":
			if level:
				return page(
					"Tier 5",
					"Click the swords to fight. Watch your first attack.",
					(
						"Watch how much Health each fighter has left."
						if hint
						else "If the same Guard is there, who will survive?"
					)
				)
			return page(
				"Room to level",
				(
					"Click the 19 gold button above Refresh to level up."
					if hint
					else "Can you still reach tier 5?"
				),
				"Check who’s first in your front row, then click the swords."
			)
	var free := page(
		"Your turn",
		"Try your own plan. Click the swords to fight.",
		"You can replay until you act next turn."
	)
	free.interactive = false
	return free


static func _lead(level: bool, hint: bool) -> Dictionary:
	if hint:
		return page(
			"Change the lead",
			"Swap Prophet of the Dust, third in front, with Old Stump.",
			(
				"Then click the swords."
				if level
				else "Then click the 19 gold button above Refresh to level up."
			)
		)
	if level:
		return page(
			"Tier 5",
			"Who could beat the Guard in one hit?",
			"Try a swap before you click the swords."
		)
	return page(
		"If the Guard returns",
		"How can you put 8 Attack in your first slot and still level up?",
		"Try a swap or spend up to 3 gold on a unit."
	)


static func _formation(me: PlayerState) -> String:
	if me.board_count() != 7 or me.hand.size() > 1:
		return "free"
	var held := &"" if me.hand.is_empty() else me.hand[0].def.id
	var first := me.board[0].def.id
	var back := me.board[4].def.id
	if first == STUMP and back == MASTER and me.board[2].def.id == PROPHET:
		if held == ARMS and me.gold == 18:
			return "bought"
		if held == &"" and (me.tier == 5 or (me.shop_units[3] == ARMS and me.gold == 21)):
			return "original"
	if first == STUMP and back == ARMS and held == MASTER and me.gold == 18 and me.tier == 4:
		return "placed"
	if me.board[0].attack() >= 8 and (me.tier == 5 or me.gold >= 19):
		return "ready"
	return "free"


static func report(flow: Practice, turn: int) -> Dictionary:
	var result := {
		"outcome": flow.outcomes[turn],
		"seen": "Review the fight or try another formation.",
		"next": "Replay before you act or keep playing.",
		"tip": "Replay and try Prophet of the Dust in the first slot."
	}
	for fight: Dictionary in flow.session.fights:
		var seats: Array = fight.players
		if fight.round == turn and GameFlow.HUMAN in seats:
			var events: Array = fight.events
			var side := seats.find(GameFlow.HUMAN)
			var other := CoreUtil.to_int(seats[1 - side])
			if other != Matchmaking.GHOST and fight.damage > 0:
				var title := (
					"You took %d from" if fight.loser == GameFlow.HUMAN else "You dealt %d to"
				)
				result.outcome = title % fight.damage + "\n" + flow.name_of(other)
			_first_hit(flow, result, events, side)
			break
	if flow.human().tier < 5:
		result.next = "Can you win and reach tier 5 this time?"
	return result


static func _starter(board: Array, uid: int) -> Dictionary:
	for unit: Dictionary in board:
		if unit.uid == uid:
			return unit
	return {}


static func _first_hit(flow: Practice, result: Dictionary, events: Array, side: int) -> void:
	var attacker := {}
	var guard := {}
	var hit := {}
	for event: Dictionary in events:
		if event.type == "attack":
			if not attacker.is_empty():
				break
			if event.side != side:
				continue
			var ours: Array = events[0].boards[side]
			var theirs: Array = events[0].boards[1 - side]
			attacker = _starter(ours, CoreUtil.to_int(event.uid))
			guard = _starter(theirs, CoreUtil.to_int(event.target_uid))
			if attacker.is_empty() or guard.is_empty() or "taunt" not in guard.keywords:
				return
		elif event.type == "damage" and event.from_attack and not attacker.is_empty():
			if event.uid == guard.uid and event.source_uid == attacker.uid:
				hit = event
				var unit := flow.content.library.get_card(StringName(str(attacker.id))).name
				var target := flow.content.library.get_card(StringName(str(guard.id))).name
				result.seen = "%s hit for %d. " % [unit, hit.amount]
				if hit.health > 0:
					result.seen += "%s still had %d Health." % [target, hit.health]
					result.next = "Can you close the gap without giving up tier 5?"
					return
				result.seen += "%s fell." % target
				if attacker.id == STUMP:
					result.next = "Could you win without buying a unit?"
				elif attacker.id == PROPHET:
					result.next = "Could you win with Old Stump still first?"
					result.tip = "Try Armsbearer behind Old Stump. Sell the unit you bench."
			elif event.uid == attacker.uid and event.source_uid == guard.uid:
				if not hit.is_empty() and attacker.id == PROPHET and event.health > 0:
					result.seen = (
						"Your Prophet hit for %d and survived with %d Health."
						% [hit.amount, event.health]
					)
				return
