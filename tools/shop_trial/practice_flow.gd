extends GameFlow
## Keep this game's accepted inputs only in memory. A retry plays the same turns against the
## same field, then hands the player the unopened shop. No player saves or ghost files.

var turns: Array[Array] = []
var outcomes: Dictionary[int, String] = {}


func start_round() -> void:
	super()
	turns.append([])


func act(action: Dictionary) -> String:
	var reason := super(action)
	if reason.is_empty():
		turns[turns.size() - 1].append(action.duplicate(true))
	return reason


func finish_round() -> Dictionary:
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
		if is_over() or not human_alive():
			return "Practice game ended early."
		start_round()
		for action: Dictionary in history[index]:
			var reason := act(action)
			if reason != "":
				return "Turn %d: %s" % [index + 1, reason]
		finish_round()
	if is_over() or not human_alive():
		return "No shop after elimination."
	return ""
