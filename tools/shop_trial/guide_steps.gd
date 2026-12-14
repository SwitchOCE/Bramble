extends RefCounted
## Read the live opening again after each action, including moves made before levelling.

const Opening := preload("res://tools/shop_trial/opening.gd")
const Practice := preload("res://tools/shop_trial/practice_flow.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const ShiftPlay := preload("res://tools/shop_trial/shift_play.gd")
const GuardPost := preload("res://src/content/pigeon/mechanics/guard_post.gd")
const LEVEL := "Click the top blue button beside the shop to level up for 15 gold."
const FIGHT := "Click the crossed swords at bottom right to fight."


static func current(flow: GameFlow, opening: int, rematch: bool, hints: bool) -> Dictionary:
	if (
		not flow is Practice
		or not Opening.SEEDS.has(opening)
		or flow.session.round_number != opening
	):
		return {}
	var me := flow.human()
	if not me.alive or me.turn_ended or me.discover_options or me.recruit_choices:
		return {}
	var trial := flow.session.recruit as Trial
	if trial != null and trial.mode == Trial.SHIFT:
		if opening != Opening.RELIEF:
			return {}
		var guide := ShiftPlay.current(flow, rematch)
		guide["foot"] = "Esc to replay or switch shops"
		return guide
	if opening == Opening.RELIEF:
		return {}
	var step: Dictionary
	if opening == Opening.FORMATION:
		step = _formation(flow, rematch, hints)
		step["foot"] = (
			"H hides hints  ·  Esc to replay" if hints else "H shows hints  ·  Esc to replay"
		)
	else:
		step = _shop(flow as Practice, opening)
		step["foot"] = "G for glass  ·  Esc to replay"
	return step


static func _formation(flow: GameFlow, rematch: bool, hints: bool) -> Dictionary:
	var me := flow.human()
	var moved := _at(me, 5, &"harvest-piper") if rematch else _at(me, 2, &"hedgerow-scout")
	var levelled := me.tier == 4 and me.gold == 0
	var can_level := me.tier == 3 and me.gold == 15 and flow.session.rules.upgrade_cost(me) == 15
	if not (can_level or levelled) or not _formation_matches(me, rematch, moved):
		return {
			"title": "Try another move",
			"action": "Keep playing, or press Esc and choose Replay from turn 5.",
			"watch": "Can you change the fight just by moving your units?"
		}
	var watch: String
	if not levelled:
		watch = "Hover the 8/10 Scout. The gold thread shows who’d get its +8 Attack."
		if moved:
			watch = "Hover the Scout on the post. The gold thread shows who’d get its +8 Attack."
		elif rematch:
			watch = "Hover the Scout on the post. If Needle Sister gets the +8, she attacks at once."
		if not hints:
			watch = "If the Scout dies, the nearest friendly Mouse gets its +8 Attack."
		return {"title": "Who gets the +8?", "action": LEVEL, "watch": watch}
	if moved:
		watch = "The post keeps its bonus. If Needle Sister gets the +8, she attacks at once."
		if rematch:
			watch = "Piper is now in line for +8 Attack. What changes without Sister’s instant attack?"
		var action := "Click the swords at bottom right. If the Scout dies, follow the spark."
		return {"title": "Time to fight", "action": action if hints else FIGHT, "watch": watch}
	if rematch:
		return {
			"title": "Who should get it?",
			"action": "Leave Scout on the post. Drag Harvest Piper from back left to back middle.",
			"watch": "Or click the swords now. Needle Sister attacks at once if she gets the +8."
		}
	watch = "Watch the gold thread shift +8 Attack from Harvest Piper to Needle Sister."
	if not hints:
		watch = "The post belongs to the slot. Who will be the nearest Mouse now?"
	return {
		"title": "Move the Scout",
		"action": "Drag the 8/10 Hedgerow Scout one slot right onto the empty Guard post.",
		"watch": watch
	}


static func _formation_matches(me: PlayerState, rematch: bool, moved: bool) -> bool:
	var scout := Opening.POST if rematch or moved else 1
	return (
		me.board_count() == 4
		and GuardPost.post_of(me.slots) == Opening.POST
		and _at(me, scout, &"hedgerow-scout")
		and me.board[scout].stats.own_attack() == 8
		and _at(me, 5 if rematch and moved else 4, &"harvest-piper")
		and _at(me, 6, &"needle-sister")
		and _at(me, 3, &"grenadier-guard")
	)


static func _at(me: PlayerState, slot: int, id: StringName) -> bool:
	return me.board[slot] != null and me.board[slot].def.id == id


static func _shop(flow: Practice, turn: int) -> Dictionary:
	var me := flow.human()
	var trial := flow.session.recruit as Trial
	var title := "Original shop"
	var watch := "Level before casting a triple reward to discover a higher tier."
	var reward: Unit
	var golden := false
	for card: Unit in me.hand:
		if card.def.id == UnitLibrary.TRIPLE_REWARD_ID:
			reward = card
		elif card.golden:
			golden = true
	if trial != null and trial.mode == Trial.STAMPED:
		title = "Fixed rewards"
		watch = "The reward tier locks when you make a triple. Levelling later won’t raise it."
	elif trial != null and trial.mode == Trial.VISITORS:
		title = "Two visitors"
		if reward == null:
			watch = "Refresh replaces visitors. Their minimum tier rises every other turn."
	var action := "A third Scout costs 2 gold. A level costs 7. With 8 gold, which comes first?"
	if turn == 4:
		action = "Two pairs can triple for 2 and 3 gold. A level costs 9. What would you sell?"
	if me.frozen:
		action = "The shop is frozen. Which third copy would you save for next turn?"
	elif me.tier > (1 if turn == 2 else 2):
		action = (
			"1 gold left. Freeze the third Scout for next turn or let it go?"
			if turn == 2
			else "2 gold left. Buy Territorial, sell for Blackthorn Sapling, or wait?"
		)
	# Once the player trades, casts or refreshes, the starting offers may be gone.
	for act: Dictionary in flow.turns[turn - 1]:
		if act["type"] not in ["upgrade", "move", "freeze"]:
			action = "Try your picks in a fight. Click the swords at bottom right when ready."
			break
	if reward != null:
		action = "Cast your reward spell now or save it for later?"
		var tier := reward.counter(&"trial_tier")
		if tier > 0:
			watch = (
				"Your tier %d reward was set when you made the triple. Levelling won’t raise it."
				% tier
			)
	if golden:
		action = "Try dragging the golden unit from your hand onto the board."
	return {"title": title, "action": action, "watch": watch}
