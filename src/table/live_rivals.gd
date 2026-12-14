extends "res://src/table/practice_flow.gd"
## Each rival shops in its own seat of this match. Keep their turns out of the
## player's history. A retry rebuilds them from the same lineup and game seed.

const Buyer := preload("res://src/table/buyer.gd")

var policies: Array[String] = []
var _buyers: Array[Buyer] = []
var _shop_open := false


func add_rival(policy: String, buyer: Buyer) -> void:
	policies.append(policy)
	_buyers.append(buyer)


func start_round() -> void:
	if _shop_open or is_over() or not human_alive():
		return
	super()
	_shop_open = true


func act(action: Dictionary) -> String:
	if not _shop_open:
		return "not in a Recruit Phase"
	return super(action)


## The controller ends the human turn explicitly. Scripted callers can finish
## directly, but a pending Keepsake must still block the whole table.
func finish_round() -> Dictionary:
	if not _shop_open or _before_shop() != "":
		return {}
	_shop_open = false
	if not human().turn_ended:
		session.end_turn(HUMAN)
	_recruit_rivals()
	return super()


func _recruit_rivals() -> void:
	for rival: PlayerState in session.alive_players():
		if rival.id == HUMAN or rival.turn_ended:
			continue
		if session.round_number == Choice.TURN:
			var pick := Choice.pick(session, rival, Choice.offers(session, rival))
			if not Choice.Keepsakes.grant(session, rival, pick):
				push_error("Could not give rival %d its Keepsake." % rival.id)
				continue
		var index := rival.id - 1
		_buyers[index].take_turn(session, rival, policies[index])


func play_out() -> void:
	if not human_alive():
		super()


## Preserve the last human fight, outcomes and shop count for review.
func play_out_round() -> bool:
	if is_over() or human_alive():
		return is_over()
	session.keep_fight_events = false
	session.start_round()
	_recruit_rivals()
	session.finish_round()
	return is_over()
