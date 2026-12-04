extends GutTest
## tools/record_at_turn opens a recorded game at a late turn on the buy screen, and what the
## screen holds there is the record's state at that turn's start: the board's units with their
## Attack, Health, golden and keywords (as drawn on the cards), the hand, the shop, gold and tier.
## The record's side is a separate replay of the record through that turn's start entry, which
## RecordReplay checks against the record's own hash.

const SCENE: PackedScene = preload("res://tools/record_at_turn/record_at_turn.tscn")
const LoadRecord := preload("res://tools/record_at_turn/record_at_turn_load.gd")
const RecordAtTurn := preload("res://tools/record_at_turn/record_at_turn.gd")
## Seeds to try, in order, for a game whose seat 0 reaches LATE.
const SEEDS: Array[int] = [5001, 5002, 5003, 5004, 5005]
const LATE: int = 10

var _content: GameContent
var _previous_directory: String
var _path: String = ""
var _entries: Array[Dictionary] = []
## Seat 0's last buy screen in the record.
var _late: int = 0


func before_all() -> void:
	_content = GameContent.load_default()
	_previous_directory = GameRecord.directory
	GameRecord.directory = "res://build/test-records"
	for game_seed: int in SEEDS:
		_path = _play(game_seed)
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(_path)
		_entries = RecordReplay.decode(bytes)["entries"]
		var turns: Array[int] = LoadRecord.seat_turns(_entries, 0)
		_late = 0
		for each: int in turns:
			_late = maxi(_late, each)
		if _late >= LATE:
			break


func after_all() -> void:
	GameRecord.directory = _previous_directory


## Plays a whole bot game, as scripts/records.sh does, and gives its record's path.
func _play(game_seed: int) -> String:
	var game: GameSession = _content.new_session(game_seed)
	game.keep_fight_events = false
	var bots: Array[Bot] = []
	for seat: int in game.players.size():
		var stream: Rng = Rng.derive(game_seed, "bot:%d" % seat)
		var bot: Bot = FlowBot.new(stream)
		if seat % 2 == 1:
			bot = RandomBot.new(stream)
		bots.append(bot)
	while not game.over:
		game.start_round()
		for player: PlayerState in game.alive_players():
			bots[player.id].take_turn(game, player.id)
		game.finish_round()
		game.events.clear()
		game.fights.clear()
	return game.record.path


func _open(turn: int) -> RecordAtTurn:
	var scene: RecordAtTurn = SCENE.instantiate() as RecordAtTurn
	scene.record_path = _path
	scene.seat = 0
	scene.turn = turn
	scene.quit_on_failure = false
	add_child_autofree(scene)
	assert_eq(scene.failure, "", "the record opens at turn %d" % turn)
	var recruit: RecruitScreen = scene.game.recruit
	# the turn's start effects and number pops played to their end
	recruit.settle()
	return scene


## What the buy screen holds: read from its cards, counters and shop wall.
func _screen_holds(scene: RecordAtTurn) -> Dictionary:
	var recruit: RecruitScreen = scene.game.recruit
	var board: Dictionary = {}
	var hand: Dictionary = {}
	var shop: Dictionary = {}
	var spells: Dictionary = {}
	for target: Dictionary in recruit._targets:
		var card: Dictionary = target.get("card", {})
		var index: int = CoreUtil.to_int(target.get("index", -1))
		var node: Control = target.get("node")
		match str(target["kind"]):
			"board":
				board[index] = _drawn(node, card)
			"hand":
				hand[index] = _drawn(node, card)
			"shop":
				shop[index] = str(card["id"])
			"spell":
				spells[index] = str(card["id"])
	var gold: GlassText = recruit._back.get_node("Button_gold/GoldValue")
	var tier: int = -1
	for child: Node in recruit._back.get_children():
		if child is L1ShopWall:
			tier = (child as L1ShopWall).tier
	return {
		"board": board,
		"hand": _in_order(hand),
		"shop_units": _in_order(shop),
		"shop_spells": _in_order(spells),
		"gold": gold.words.to_int(),
		"tier": tier,
	}


## A card as drawn: its card id, and for a unit the numbers, gilt and keyword pills on its face.
func _drawn(node: Control, card: Dictionary) -> Dictionary:
	var out: Dictionary = {"id": str(card["id"])}
	if not node is GlassCard:
		return out
	var glass: GlassCard = node
	var keywords: Array[String] = []
	for id: Variant in CoreUtil.to_array(card.get("keywords", [])):
		keywords.append(str(id))
	var pills: Array[String] = []
	for child: Node in glass.get_children():
		if child is KeywordMark and String(child.name).begins_with("Pill_"):
			var term: Dictionary = (child as KeywordMark).term
			if keywords.has(str(term.get("id", ""))):
				pills.append(str(term["id"]))
	keywords.sort()
	pills.sort()
	(
		out
		. merge(
			{
				"attack": glass.attack,
				"health": glass.health,
				"golden": glass.golden,
				"keywords": keywords,
				"keyword_pills": pills,
			}
		)
	)
	return out


## The record's state at turn's start, for seat 0.
func _record_holds(turn: int) -> Dictionary:
	var start: int = LoadRecord.start_index(_entries, turn)
	var rebuilt: Dictionary = RecordReplay.rebuild(_entries.slice(0, start + 1))
	assert_true(CoreUtil.to_bool(rebuilt.get("ok", false)), str(rebuilt.get("message", "")))
	var session: GameSession = rebuilt["session"]
	var me: PlayerState = session.player(0)
	var board: Dictionary = {}
	for unit: Unit in me.board_units():
		board[unit.slot] = _unit(unit)
	var hand: Array = []
	for unit: Unit in me.hand:
		hand.append(_unit(unit))
	return {
		"board": board,
		"hand": hand,
		"shop_units": Array(me.shop_units).map(func(id: StringName) -> String: return String(id)),
		"shop_spells": Array(me.shop_spells).map(func(id: StringName) -> String: return String(id)),
		"gold": me.gold,
		"tier": me.tier,
	}


## A unit as the record holds it; keyword_pills are every keyword the card is shown with.
func _unit(unit: Unit) -> Dictionary:
	var out: Dictionary = {"id": String(unit.def.id)}
	if unit.is_spell():
		return out
	var keywords: Array[String] = []
	keywords.assign(Array(unit.keyword_ids()))
	keywords.sort()
	(
		out
		. merge(
			{
				"attack": unit.attack(),
				"health": unit.health(),
				"golden": unit.golden,
				"keywords": keywords,
				"keyword_pills": _pills_of(unit),
			}
		)
	)
	return out


## The unit's keywords that get a pill of their own on the card (CardTerms.pills).
func _pills_of(unit: Unit) -> Array[String]:
	var view: Dictionary = unit.view()
	var keywords: Array = CoreUtil.to_array(view["keywords"])
	var out: Array[String] = []
	for pill: Dictionary in CardTerms.pills(view, _content.display_table()):
		if keywords.has(str(pill.get("id", ""))):
			out.append(str(pill["id"]))
	out.sort()
	return out


static func _in_order(by_index: Dictionary) -> Array:
	var keys: Array = by_index.keys()
	keys.sort()
	return keys.map(func(key: Variant) -> Variant: return by_index[key])


func _expect_same(shown: Dictionary, recorded: Dictionary, turn: int) -> void:
	var shown_board: Dictionary = shown["board"]
	var record_board: Dictionary = recorded["board"]
	assert_eq(shown_board, record_board, "turn %d: the board on the buy screen" % turn)
	for key: String in ["hand", "shop_units", "shop_spells"]:
		var shown_cards: Array = shown[key]
		var record_cards: Array = recorded[key]
		assert_eq(shown_cards, record_cards, "turn %d: %s on the buy screen" % [turn, key])
	for key: String in ["gold", "tier"]:
		var shown_number: int = shown[key]
		var record_number: int = recorded[key]
		assert_eq(shown_number, record_number, "turn %d: %s on the buy screen" % [turn, key])


func test_the_record_reaches_a_late_turn() -> void:
	assert_gte(_late, LATE, "seat 0 of one of seeds %s reached turn %d" % [SEEDS, LATE])


func test_a_late_turn_shows_the_records_state() -> void:
	var scene: RecordAtTurn = _open(_late)
	var shown: Dictionary = _screen_holds(scene)
	var recorded: Dictionary = _record_holds(_late)
	var board: Dictionary = recorded["board"]
	assert_gt(board.size(), 2, "a late board with units on it")
	_expect_same(shown, recorded, _late)


## The comparison can fail: another turn's buy screen does not match this turn's record.
func test_another_turns_screen_does_not_match() -> void:
	var other: int = _late - 3
	var late_board: Dictionary = _record_holds(_late)["board"]
	var other_board: Dictionary = _record_holds(other)["board"]
	assert_ne(other_board, late_board, "turn %d's board differs" % other)
	var shown_board: Dictionary = _screen_holds(_open(other))["board"]
	assert_ne(shown_board, late_board, "turn %d's screen is not turn %d's" % [other, _late])


func test_refuses_a_seat_it_cannot_draw_and_a_turn_out_of_the_record() -> void:
	var seat: Dictionary = LoadRecord.load_record(_path, 1, 2)
	assert_false(CoreUtil.to_bool(seat["ok"]))
	assert_string_contains(str(seat["message"]), "only seat 0 can be shown")
	var past: Dictionary = LoadRecord.load_record(_path, 0, _late + 1)
	assert_false(CoreUtil.to_bool(past["ok"]))
	assert_string_contains(str(past["message"]), "no buy screen at turn %d" % (_late + 1))
