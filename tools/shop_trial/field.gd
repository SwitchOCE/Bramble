extends RefCounted
## Generate the opponents locally, once per matchup. No shipped runs and no persistent store.

const Practice := preload("res://tools/shop_trial/practice_flow.gd")
const Choice := preload("res://tools/shop_trial/grove_choice.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Buyer := preload("res://tools/shop_trial/buyer.gd")
const ShiftBuyer := preload("res://tools/shop_trial/shift_buyer.gd")
const GroveBuyer := preload("res://tools/shop_trial/grove_field_buyer.gd")
const Formation := preload("res://tools/shop_trial/grove_field_formation.gd")
const LINES: Array[String] = [Buyer.BOARD, Buyer.PAIRS, Buyer.LEVELS]
const GUIDED_SEED := 700
const FULL_SHIFT_SEED := 900

var runs: Dictionary[int, GhostRun] = {}
var signature := ""
var source_seed := -1


static func has_keepsakes(variant: String, field_seed: int) -> bool:
	return variant == Trial.SHIFT and field_seed not in [GUIDED_SEED, FULL_SHIFT_SEED]


## Reserve a separate block of seven opponent streams for a full game.
## No draws from the player's shop or combat streams. --field 900 pins the old field.
static func full_seed(game_seed: int, args: PackedStringArray) -> int:
	var at := args.find("--field")
	if at >= 0:
		if at + 1 >= args.size() or not args[at + 1].is_valid_int():
			return -1
		var requested := args[at + 1].to_int()
		return requested if requested >= 0 and requested <= Rng.MASK else -1
	return 1000 + 8 * posmod(game_seed, 500_000_000)


## Keep both comparison lineups. On a new field replace one pairs buyer and
## shuffle all seven seats so no portrait always signals the same approach.
static func lineup(variant: String, field_seed: int) -> Array[String]:
	var buyers: Array[String] = []
	for i: int in 7:
		buyers.append(LINES[i % LINES.size()])
	if variant != Trial.SHIFT or field_seed == GUIDED_SEED:
		return buyers
	buyers[3] = ShiftBuyer.LINE
	buyers[6] = ShiftBuyer.LINE
	if field_seed != FULL_SHIFT_SEED:
		buyers[4] = GroveBuyer.LINE
		Rng.derive(field_seed, "practice-seats").shuffle(buyers)
	return buyers


func generate(content: GameContent, variant: String, field_seed: int) -> String:
	runs.clear()
	for seat: int in range(1, 8):
		var problem := add_run(content, variant, field_seed, seat)
		if not problem.is_empty():
			return problem
	return ""


func add_run(content: GameContent, variant: String, field_seed: int, seat: int) -> String:
	if not Trial.compatible(content, variant):
		return "Cannot build practice opponents with different card rules."
	var build := Trial.identity(variant)
	if runs.is_empty():
		source_seed = field_seed
		signature = build["rules_hash"]
	elif source_seed != field_seed or signature != build["rules_hash"]:
		return "Cannot mix practice fields or rules."
	var game := content.new_session(field_seed + seat)
	var recipe := game.record_recipe
	Trial.install(game, variant)
	game.keep_fight_events = false
	var turns: Array[Dictionary] = []
	var buyer := Buyer.new()
	var policy := lineup(variant, field_seed)[seat - 1]
	var recorded := buyer
	if policy == ShiftBuyer.LINE:
		recorded = ShiftBuyer.new()
	elif policy == GroveBuyer.LINE:
		recorded = GroveBuyer.new()
	elif has_keepsakes(variant, field_seed):
		recorded = Formation.new()
	while not game.over:
		game.start_round()
		for p: PlayerState in game.alive_players():
			# Give the recorded buyer and its sparring partners the same opportunity.
			var pick := &""
			if game.round_number == Choice.TURN and has_keepsakes(variant, field_seed):
				pick = Choice.pick(game, p, Choice.offers(game, p))
				if not Choice.Keepsakes.grant(game, p, pick):
					return "Could not give a practice opponent its Keepsake."
			var active := recorded if p.id == 0 else buyer
			active.take_turn(game, p, policy if p.id == 0 else LINES[p.id % 3])
			if p.id == 0:
				if pick != &"":
					var action := {"type": "keepsake", "id": String(pick)}
					active.acts.push_front({"action": action, "result": ""})
				turns.append(
					{
						"turn": game.round_number,
						"tier": p.tier,
						"health": p.health,
						"armor": p.armor,
						"gold": p.gold,
						"acts": active.acts,
						"payload": RecordState.fight_players(game)[0]
					}
				)
		game.finish_round()
	var header := {"recipe": recipe, "build": build, "mode": "live", "seed": str(game.seed_value)}
	var metadata := {"label": policy, "player": "trial", "made": "local-trial"}
	var trace := GhostJson.encode(turns).sha256_text()
	var cut := GhostRunWriter._encode(header, trace, turns, game, metadata)
	return _load_run(content, seat, cut)


func _load_run(content: GameContent, seat: int, cut: Dictionary) -> String:
	if not cut["ok"]:
		return str(cut["message"])
	var data: PackedByteArray = cut["bytes"]
	var parsed := GhostRun.parse(data, content.library, content.registry)
	if not parsed["ok"]:
		return str(parsed["message"])
	if parsed["info"]["rules_hash"] != signature:
		return "Incompatible practice field."
	runs[seat] = parsed["run"]
	return ""


func match_game(content: GameContent, variant: String, game_seed: int) -> Practice:
	if not Trial.compatible(content, variant):
		return null
	if runs.size() != 7 or signature != Trial.identity(variant)["rules_hash"]:
		return null
	var flow := Practice.new()
	flow.keepsakes_enabled = has_keepsakes(variant, source_seed)
	flow.content = content
	flow.game_seed = game_seed
	flow.session = content.new_async_session(game_seed, runs)
	if flow.session == null:
		return null
	Trial.install(flow.session, variant)
	return flow
