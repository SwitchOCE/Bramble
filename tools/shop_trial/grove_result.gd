extends "res://tools/shop_trial/practice_result.gd"
## Full games only. Put a fight the player can change alongside the final standings.

const FightTable := preload("res://tools/shop_trial/grove_fight_table.gd")
const GuardPosts := preload("res://tools/shop_trial/guard_posts.gd")
const Framing := preload("res://tools/shop_trial/grove_result_framing.gd")
const Rewatch := preload("res://tools/shop_trial/grove_rewatch.gd")
const MINT := Color("afe5d8")
const AMBER := Color("ffd08b")
const CENTER := 1330

var featured := -1
var survivors: Array[Dictionary] = []
var lost := false
var previous_finish := ""
var _content: GameContent
var _recordings: Array[Dictionary] = []
var _rewatch: Rewatch
var _questions: Dictionary[int, String] = {}
var _level_prompt: String:
	get:
		# A challenge can feature a different loss after the match is complete.
		return _questions.get(featured, "") if lost else ""


## A first-place finish celebrates the latest win, even if the last fight was a draw.
## Otherwise revisit a loss. Retried turns already have their new fight in this session.
func remember(flow: GameFlow, first_shop := 1) -> void:
	_content = flow.content
	watch_fight = _watch
	var fights: Dictionary[int, Dictionary] = {}
	for fight: Dictionary in flow.session.fights:
		var seats: Array = fight["players"]
		if GameFlow.HUMAN in seats:
			fights[fight["round"]] = fight
	var last_win := -1
	var last_draw := -1
	var losses: Array[int] = []
	for i: int in boards.size():
		var fight: Dictionary = fights[boards[i]["turn"]]
		# Retain only logs paired with the player's starting boards. A retry carries
		# those boards forward, never the recordings or the rest of this session.
		_recordings.append(
			{"events": fight["events"], "damage": fight["damage"], "loss": flow._loss_parts(fight)}
		)
		# Keep the whole match available for review. The next suggestion should
		# follow the player's latest attempt, even if an earlier loss was closer.
		var turn := CoreUtil.to_int(boards[i]["turn"])
		if turn < first_shop and i + 1 < boards.size():
			continue
		if fight["loser"] == GameFlow.HUMAN:
			losses.append(i)
			if turn >= first_shop:
				_questions[i] = _level_question(flow.session.events, turn)
		elif fight["result"]["winner"] == -1:
			last_draw = i
		else:
			last_win = i
	if your_place() == 1 or losses.is_empty():
		featured = last_win if last_win >= 0 else last_draw
		if last_win >= 0:
			survivors = _remaining(flow.content, fights[boards[last_win]["turn"]])
		return
	lost = true
	# Small opening boards naturally leave few survivors. Prefer a developed
	# shop when one is available, then fewest survivors, least Health, latest.
	var fewest := GlassScreen.BOARD_SLOTS + 1
	var least := 0
	var opening_only: bool = boards[losses[-1]]["turn"] <= 3
	for i: int in losses:
		var turn := CoreUtil.to_int(boards[i]["turn"])
		if turn <= 3 and not opening_only:
			continue
		var fight: Dictionary = fights[turn]
		var result: Dictionary = fight["result"]
		var left: Array = result["survivors"][result["winner"]]
		if left.size() > fewest:
			continue
		var cards := _remaining(flow.content, fight)
		var health := _health(cards)
		if left.size() < fewest or health <= least:
			fewest = left.size()
			least = health
			featured = i
			survivors = cards


## The log records the price actually paid after discounts. Count only paid levels
## in this shop. The player may also have bought units or spent gold on spells.
static func _level_question(events: Array[Dictionary], turn: int) -> String:
	var gold := 0
	var levels := 0
	var tier := 0
	for event: Dictionary in events:
		if event.get("type") != "upgrade" or event.get("round") != turn:
			continue
		if event.get("player") != GameFlow.HUMAN:
			continue
		var cost := CoreUtil.to_int(event.get("cost", -1))
		if cost == 0:
			continue
		tier = CoreUtil.to_int(event.get("tier"))
		if cost < 0 or tier < 2:
			return ""
		gold += cost
		levels += 1
	if levels == 0:
		return ""
	var purchase := "Tier %d" % tier if levels == 1 else "%d levels" % levels
	return "%s cost you %d gold. What else could you buy?" % [purchase, gold]


func finish_label() -> String:
	return "%s on turn %d" % [ordinal(your_place()), round_number]


func show_board(index: int) -> void:
	var opening := _review == null
	super(index)
	if opening:
		FightTable.new().install(_review)
		_review._stage.add_child(GuardPosts.new(_review))


func _watch(index: int) -> void:
	_stage.hide()
	if _review != null:
		_review.hide()
		_review.process_mode = Node.PROCESS_MODE_DISABLED
		_buttons.hide()
	_rewatch = Rewatch.new()
	add_child(_rewatch)
	_rewatch.back_requested.connect(close_review)
	_rewatch.retry_requested.connect(retry_requested.emit.bind(index))
	_rewatch.watch(boards[index], _recordings[index], _content, _review != null)


func close_review() -> void:
	if _rewatch == null:
		super()
		return
	remove_child(_rewatch)
	_rewatch.queue_free()
	_rewatch = null
	if _review != null:
		_review.process_mode = Node.PROCESS_MODE_INHERIT
		_review.show()
		_buttons.show()
	else:
		_stage.show()


## Use the fight screen's final numbers, including arrivals and returns.
static func _remaining(content: GameContent, selected: Dictionary) -> Array[Dictionary]:
	var events: Array = selected["events"]
	var catalog := {}
	ViewAdapter.add_fight_cards(content, events, catalog)
	var seats: Array = selected["players"]
	var replay := FightReplay.build({"you_side": seats.find(GameFlow.HUMAN)}, events, catalog)
	var winner := CoreUtil.to_int(selected["result"]["winner"])
	var cards: Array[Dictionary] = []
	for unit: Variant in replay.boards[winner]:
		if unit is Dictionary:
			cards.append(unit)
	return cards


static func _health(cards: Array[Dictionary]) -> int:
	var total := 0
	for unit: Dictionary in cards:
		total += CoreUtil.to_int(unit["health"])
	return total


func _build() -> void:
	if featured < 0:
		super()
		return
	_stage = GlassUi.stage(self)
	GlassUi.backdrop(_stage)
	GlassUi.vignette(_stage)
	_standings()
	_highlight()


func _standings() -> void:
	Framing.result_panel(_stage, Rect2(140, 90, 740, 900))
	var place := "You won" if your_place() == 1 else "You placed %s" % ordinal(your_place())
	GlassUi.title(_stage, place, 510, 136, 54, AMBER)
	var subtitle := "Turn %d" % round_number
	if not previous_finish.is_empty():
		subtitle += "   ·   Last time, %s" % previous_finish
	GlassUi.title(_stage, subtitle, 510, 204, 25, GlassUi.MUTED)
	for i: int in standings.size():
		var row := standings[i]
		var y := ROW_TOP + i * ROW_STEP
		var you: bool = row["you"]
		Framing.standing(_stage, CoreUtil.to_int(row["place"]), y, you)
		GlassUi.portrait(_stage, str(row["portrait"]), Vector2(254, y), 60, you)
		var colour := Framing.HONEY if you else Color.TRANSPARENT
		GlassUi.text_at(_stage, str(row["name"]), Vector2(338, y + 12), 28, colour)
		Framing.health(_stage, CoreUtil.to_int(row["health"]), y)
	Framing.action(
		_stage, "Play again", Vector2(195, 870), 224, play_again_requested.emit, not lost
	)
	Framing.action(_stage, "Start screen", Vector2(435, 870), 230, start_screen_requested.emit)
	Framing.action(_stage, "Quit", Vector2(681, 870), 144, quit_requested.emit)


func _highlight() -> void:
	var board := boards[featured]
	var turn := CoreUtil.to_int(board["turn"])
	var opponent: Dictionary = board["opponent"]
	Framing.result_panel(_stage, Rect2(910, 90, 840, 900))
	Framing.table(_stage)
	var heading := "Turn %d   ·   %s" % [turn, opponent["name"]]
	GlassUi.title(_stage, heading, CENTER, 156, 32, MINT)
	var victory := not lost and not survivors.is_empty()
	GlassUi.title(_stage, "Your last victory" if victory else outcomes[turn], CENTER, 205, 48)
	if survivors.is_empty():
		GlassUi.portrait(_stage, str(opponent["portrait"]), Vector2(CENTER - 108, 360), 216, false)
		GlassUi.title(_stage, "Can you break the tie?", CENTER, 688, 35, AMBER)
	else:
		_show_survivors()
		if victory:
			GlassUi.title(_stage, outcomes[turn], CENTER, 716, 27)
	Framing.action(_stage, "See boards", Vector2(954, 802), 240, show_board.bind(featured))
	Framing.action(_stage, "Watch fight", Vector2(1210, 802), 240, _watch.bind(featured))
	Framing.action(
		_stage,
		"Retry turn %d" % turn,
		Vector2(1466, 802),
		240,
		retry_requested.emit.bind(featured),
		lost
	)
	var note := "Retry reopens this shop and replaces the rest of the game."
	GlassUi.title(_stage, note, CENTER, 898, 24, GlassUi.MUTED)


func _show_survivors() -> void:
	var count := survivors.size()
	var height := minf(340.0, (744.0 / count - 14.0) / 0.56)
	var box := GlassCard.card_size(height)
	for i: int in count:
		var unit := survivors[i]
		var card := GlassCard.new()
		card.card_height = height
		card.art = GlassPieces.art(str(unit["art"]))
		card.golden = unit["golden"]
		card.max_health = CoreUtil.to_int(unit["max_health"])
		card.set_numbers(CoreUtil.to_int(unit["attack"]), CoreUtil.to_int(unit["health"]))
		var x := CENTER + (i - (count - 1) * 0.5) * (box.x + 14)
		card.position = (Vector2(x, 466) - box * 0.5).round()
		var light := L1Light.make(L1Light.Shape.CARD, Rect2(card.position, box), AMBER, "Glow")
		light.glow(Vector3(3, 14, 0.35), Vector3(5, 55, 0.22)).breathe(5.6, 0.17)
		_stage.add_child(light)
		_stage.add_child(card)
	var side := "Their" if lost else "Your"
	var line := "%s %d survivors had %d Health between them." % [side, count, _health(survivors)]
	if count == 1:
		line = "%s survived with %d Health." % [survivors[0]["name"], _health(survivors)]
	GlassUi.title(_stage, line, CENTER, 670, 30, AMBER)
	if lost:
		var question := _level_prompt
		if question.is_empty():
			question = "Could a different formation stop %s?" % ("it" if count == 1 else "them")
		GlassUi.title(_stage, question, CENTER, 716, 27)
