extends SceneTree
## Replay each turn 5 from its seed, then change a single position on a real retry.

const Field := preload("res://tools/shop_trial/field.gd")
const Opening := preload("res://tools/shop_trial/opening.gd")
const Practice := preload("res://tools/shop_trial/practice_flow.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const GuardPost := preload("res://src/content/pigeon/mechanics/guard_post.gd")
const TURN := Opening.FORMATION


func _initialize() -> void:
	var content := GameContent.load_default()
	var field := Field.new()
	assert(field.generate(content, Trial.STAMPED, 700) == "")
	for value: int in [Opening.SEEDS[TURN], Opening.REMATCH_SEED]:
		assert(_check_opening(field, content, value))
	print("PASS: both turn 5 shops and fights repeat. Each level and move turns -6 into +6.")
	quit()


func _check_opening(field: Field, content: GameContent, value: int) -> bool:
	var rematch := value == Opening.REMATCH_SEED
	var flow := field.match_game(content, Trial.STAMPED, value)
	assert(Opening.prepare(flow, TURN) == "")
	flow.start_round()
	var shop := ViewAdapter.recruit_state(flow)
	var me := flow.human()
	assert(me.gold == 15 and flow.session.rules.upgrade_cost(me) == me.gold)
	var scout := me.board[2 if rematch else 1]
	assert(scout.def.id == &"hedgerow-scout" and scout.stats.own_attack() == 8)
	assert(me.board[3].def.id == &"grenadier-guard")
	assert(me.board[4].def.id == &"harvest-piper" and me.board[6].def.id == &"needle-sister")
	assert(GuardPost.post_of(me.slots) == 2 and me.slots[2].renown == 3)
	assert(me.board[1 if rematch else 2] == null)
	var loss := _fight(flow, false)
	assert(loss["opponent"] == (2 if rematch else 5))
	for move: bool in [false, true]:
		var retry := field.match_game(content, Trial.STAMPED, flow.game_seed)
		assert(retry.repeat_before(flow.turns, TURN) == "")
		retry.start_round()
		assert(ViewAdapter.recruit_state(retry) == shop)
		var fight := _fight(retry, move)
		assert(fight["opponent"] == loss["opponent"])
		if not move:
			assert(fight["events"] == loss["events"])
	return true


func _fight(flow: Practice, move: bool) -> Dictionary:
	var rematch := flow.game_seed == Opening.REMATCH_SEED
	assert(flow.act({"type": "upgrade"}) == "")
	assert(flow.human().tier == 4 and flow.human().gold == 0)
	if move:
		var source := 4 if rematch else 1
		assert(flow.act({"type": "move", "from": source, "to": source + 1}) == "")
	var fight := flow.finish_round()
	assert(fight["damage"] == 6 and fight["loser"] == (fight["opponent"] if move else 0))
	# On the rematch the Piper moves into a tie and inherits ahead of the Sister.
	var sister := move != rematch
	var piper_slot := 5 if rematch and move else 4
	var giver := -1
	var heir := -1
	var struck := false
	for event: Dictionary in fight["events"]:
		if event.get("side", -1) != fight["you_side"]:
			continue
		if event["type"] == "trigger" and event["mechanic"] == "mouse_hand_me_down":
			assert(event["slot"] == (2 if move or rematch else 1))
			giver = event["uid"]
		elif event["type"] == "buff" and giver >= 0 and event["source_uid"] == giver:
			assert(event["slot"] == (6 if sister else piper_slot))
			assert(event["attack"] == (12 if sister else 11))
			heir = event["uid"]
		elif event["type"] == "attack" and event["uid"] == heir and event["out_of_turn"]:
			struck = true
	assert(heir >= 0 and struck == sister)
	return fight
