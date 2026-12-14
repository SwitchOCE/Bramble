extends Node
## Add --procession --understudy to play each line in the real Practice field.

const Challenge := preload("res://tools/shop_trial/grove_challenge.gd")
const Flank := preload("res://tools/shop_trial/grove_flank.gd")
const Field := preload("res://tools/shop_trial/field.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")

var _field := Field.new()
var _content := Trial.content_for(Trial.SHIFT)
var _opening := {}


func _ready() -> void:
	var both := PackedStringArray(["--procession", "--understudy"])
	assert(Challenge.offered_seed([]) == Challenge.SEED)
	assert(Challenge.offered_seed(["--field", "1824"]) == Challenge.SEED)
	assert(Challenge.offered_seed(both) == Flank.SEED)
	assert(Challenge.offered_seed(both + PackedStringArray(["--field", "2464"])) == Flank.SEED)
	for flag: String in ["--procession", "--understudy", "--graft", "--ribbon", "--trail"]:
		assert(Challenge.offered_seed([flag]) == 0)
	var trail := both + PackedStringArray(["--trail"])
	assert(Challenge.offered_seed(trail) == Challenge.Apple.SEED)
	assert(Challenge.offered_seed(trail + PackedStringArray(["--field", "2464"])) == 0)
	for extra: PackedStringArray in [["--graft"], ["--ribbon"], ["--field", "1824"], ["--field"]]:
		assert(Challenge.offered_seed(both + extra) == 0)
		assert(Challenge.offered_seed(trail + extra) == 0)
	var seed_to_play := Challenge.offered_seed(OS.get_cmdline_user_args())
	if seed_to_play == Challenge.Apple.SEED:
		assert(_field.generate(_content, Trial.SHIFT, 2536) == "")
		assert(_apple(true) and _apple(false) and _apple(true, true))
		print("PASS One Bad Apple · level, buy both or swap Wheat Raider")
	elif seed_to_play == Flank.SEED:
		assert(_field.generate(_content, Trial.SHIFT, 2464) == "")
		assert(_play(0, -1, -1, 16, "You took 8 damage", "Both Husk Sentries"))
		assert(_play(1, 0, 4, 11, "You dealt 8 damage", "Sword-heir reached 43"))
		assert(_play(2, 1, 0, 11, "You took 11 damage", "came back with 3 Health"))
		assert(_play(2, 0, 4, 10, "You dealt 8 damage", "Fencing Master in the back for 11"))
		assert(_over_budget())
		print("PASS Past the Guard · four formations from the same opening")
	print("PASS Practice challenge offers")
	get_tree().quit()


func _apple(level: bool, swap_raider := false) -> bool:
	var flow := _field.match_game(_content, Trial.SHIFT, Challenge.Apple.SEED)
	assert(Challenge.prepare(flow, []) == "")
	flow.start_round()
	var me := flow.human()
	assert(me.gold == 19 and flow.session.rules.upgrade_cost(me) == me.gold)
	var trail: Dictionary = Trial.economy(flow.session, me)["trail"]
	assert(trail.slot == 3 and me.shop_units[3] == Challenge.Apple.APPLE)
	assert(trail.id == Challenge.Apple.PLAGUE and trail.price == 6)
	assert("19 gold" in Challenge.Apple.current(flow, false).action)
	if level:
		assert(flow.act({"type": "upgrade"}) == "")
		assert(Trial.economy(flow.session, me).trail == trail and me.gold == 0)
		assert("Swapping" in Challenge.Apple.current(flow, false).watch)
		assert("Wheat Raider" in Challenge.Apple.current(flow, true).watch)
		if swap_raider:
			assert(flow.act({"type": "move", "from": 4, "to": 1}) == "")
	else:
		for slot: int in [3, 5]:
			assert(flow.act({"type": "buy", "index": 3}) == "")
			var hand := me.hand.size() - 1
			assert(flow.act({"type": "play", "hand": hand, "slot": slot, "swap": true}) == "")
			if slot == 3:
				assert("6 gold" in Challenge.Apple.current(flow, false).title)
		assert(me.gold == 9 and me.board[5].def.id == Challenge.Apple.PLAGUE)
	assert(flow.act({"type": "end_turn"}) == "")
	flow.finish_round()
	flow.start_round()
	var report := Challenge.Apple.report(flow, 7)
	if swap_raider:
		assert(report.outcome == "You dealt 8 damage" and "Needle Page" in report.seen)
		assert("Regimental Sergeant Major" in report.tip and "level" not in report.next)
		assert(flow.act({"type": "refresh"}) == "")
		return "Needle Page" not in Challenge.Apple.follow_up(flow, report, true).watch
	if level:
		return report.outcome == "You took 8 damage" and not report.won
	assert(report.outcome == "You dealt 8 damage" and "Pip fell" in report.seen)
	assert("for 5" in report.seen and "Sharpen" in report.tip)
	assert(flow.act({"type": "upgrade"}) == "")
	for index: int in 2:
		assert(flow.act({"type": "buy", "spell": true, "index": index}) == "")
		assert(flow.act({"type": "play", "hand": 2, "target": me.board[5].uid}) == "")
	assert("7 gold left" in Challenge.Apple.follow_up(flow, report, false).watch)
	assert("Sharpen" not in Challenge.Apple.follow_up(flow, report, true).watch)
	assert(flow.act({"type": "end_turn"}) == "")
	flow.finish_round()
	flow.start_round()
	var finish := Challenge.Apple.report(flow, 8)
	assert("You kept 7 gold." in finish.next and me.gold != 7)
	return finish.outcome == "You dealt 9 damage" and finish.seen == "Two wins and tier 5."


func _play(rolls: int, offer: int, slot: int, left: int, outcome: String, detail: String) -> bool:
	var flow := _field.match_game(_content, Trial.SHIFT, Flank.SEED)
	var boards: Array[Dictionary] = []
	assert(Challenge.prepare(flow, boards) == "")
	flow.start_round()
	assert(boards.size() == 6 and flow.session.round_number == 7)
	assert(flow.human().gold == 16 and flow.turns[-1].is_empty())
	if _opening.is_empty():
		_opening = ViewAdapter.recruit_state(flow)
	assert(ViewAdapter.recruit_state(flow) == _opening)
	var guide := Flank.new()
	assert(guide.current(flow, false).title == "Past the Guard")
	for i: int in rolls:
		assert(flow.act({"type": "refresh"}) == "")
		assert(guide.current(flow, false).title == "Spent %d of 6 gold" % (i + 1))
	if offer >= 0:
		assert(flow.act({"type": "buy", "index": offer}) == "")
		assert(guide.current(flow, true).title == "Spent %d of 6 gold" % (16 - left))
		assert(flow.act({"type": "play", "hand": 0, "slot": slot, "swap": true}) == "")
	assert(flow.human().gold == left)
	assert(flow.act({"type": "end_turn"}) == "")
	flow.finish_round()
	flow.start_round()
	var report := Flank.report(flow, 7)
	print(report.outcome, " · ", report.seen, " · ", left, " gold left")
	return report.outcome == outcome and detail in report.seen


func _over_budget() -> bool:
	var flow := _field.match_game(_content, Trial.SHIFT, Flank.SEED)
	assert(Challenge.prepare(flow, []) == "")
	flow.start_round()
	assert(flow.act({"type": "buy", "index": 0}) == "")
	assert(flow.act({"type": "sell", "hand": 0}) == "")
	assert(Flank.spent(flow.session, 7) == 5)
	assert(flow.act({"type": "buy", "index": 1}) == "")
	assert(Flank.new().current(flow, false).title == "Spent 10 gold")
	assert(flow.act({"type": "end_turn"}) == "")
	flow.finish_round()
	flow.start_round()
	return Flank.report(flow, 7).outcome == flow.outcomes[7]
