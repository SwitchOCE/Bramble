extends GameFlow
## Keep this game's accepted inputs only in memory. A retry plays the same turns against the
## same field, then hands the player the unopened shop. No player saves or ghost files.

const Trial := preload("res://src/table/trial_recruit.gd")
const Choice := preload("res://src/table/grove_choice.gd")

var turns: Array[Array] = []
var outcomes: Dictionary[int, String] = {}
var require_keepsake_choice := false
var keepsakes_enabled := false
var _offers: Array[StringName] = []


func keepsake_offers() -> Array[StringName]:
	return _offers.duplicate()


func auto_keepsake() -> StringName:
	return Choice.pick(session, human(), _offers)


func start_round() -> void:
	super()
	turns.append([])
	_offers.clear()
	if keepsakes_enabled and session.round_number == Choice.TURN and human_alive():
		_offers = Choice.offers(session, human())


func _choose(id: StringName) -> String:
	if id not in _offers or not human_alive() or human().turn_ended:
		return "Choose one of the two Keepsakes."
	if not Choice.Keepsakes.grant(session, human(), id):
		return "Could not take that Keepsake."
	turns[turns.size() - 1].append({"type": "keepsake", "id": String(id)})
	_offers.clear()
	return ""


## The controller always requires a choice. Direct scripted buyers drive the
## regular shop API without a controller, so record their choice before the buy.
func _before_shop() -> String:
	if _offers.is_empty():
		return ""
	if require_keepsake_choice:
		return "Choose a Keepsake first."
	return _choose(auto_keepsake())


func act(action: Dictionary) -> String:
	if action.get("type") == "keepsake":
		return _choose(StringName(CoreUtil.to_text(action.get("id", ""))))
	var pending := _before_shop()
	if pending != "":
		return pending
	var reason: String
	if action.get("type") == "swap_hand":
		var trial := session.recruit as Trial
		if trial == null or turns.is_empty() or session.over:
			return "You can only swap units in your shop."
		reason = trial.swap_hand(human(), action)
	else:
		reason = super(action)
	if reason.is_empty():
		turns[turns.size() - 1].append(action.duplicate(true))
	return reason


func finish_round() -> Dictionary:
	if _before_shop() != "":
		return {}
	var record := super()
	if record.is_empty():
		return record
	var turn := session.round_number
	if not _has_winner(record):
		outcomes[turn] = "Draw"
	elif record["loser"] == HUMAN:
		outcomes[turn] = "You took %d damage" % record["damage"]
	elif record["loser"] == Matchmaking.GHOST:
		outcomes[turn] = "You beat the ghost"
	else:
		outcomes[turn] = "You dealt %d damage" % record["damage"]
	return record


## Called on a fresh match, before GameController starts the chosen turn.
func repeat_before(history: Array[Array], turn: int) -> String:
	if turn < 1 or turn > history.size() or session.round_number != 0:
		return "Missing practice turn."
	for index: int in range(turn - 1):
		var reason := repeat_turn(history[index])
		if reason != "":
			return reason
	return ""


## A retry can yield between turns while the entire table catches up.
func repeat_turn(actions: Array) -> String:
	if is_over() or not human_alive():
		return "Practice game ended early."
	start_round()
	if not _offers.is_empty():
		if actions.is_empty() or CoreUtil.to_dict(actions[0]).get("type") != "keepsake":
			return "Missing Keepsake choice for turn %d." % Choice.TURN
	for action: Dictionary in actions:
		var reason := act(action)
		if reason != "":
			return "Turn %d: %s" % [session.round_number, reason]
	finish_round()
	if is_over() or not human_alive():
		return "No shop after elimination."
	return ""
