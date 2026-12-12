extends RefCounted
## Generate the opponents locally, once per matchup. No shipped runs and no persistent store.

const Practice := preload("res://tools/shop_trial/practice_flow.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Buyer := preload("res://tools/shop_trial/buyer.gd")
const LINES: Array[String] = [Buyer.BOARD, Buyer.PAIRS, Buyer.LEVELS]

var runs: Dictionary[int, GhostRun] = {}
var signature := ""


func generate(content: GameContent, variant: String, field_seed: int) -> String:
	runs.clear()
	for seat: int in range(1, 8):
		var problem := add_run(content, variant, field_seed, seat)
		if not problem.is_empty():
			return problem
	return ""


func add_run(content: GameContent, variant: String, field_seed: int, seat: int) -> String:
	var build := Trial.identity(variant)
	if runs.is_empty():
		signature = build["rules_hash"]
	elif signature != build["rules_hash"]:
		return "Cannot mix practice rules."
	var game := content.new_session(field_seed + seat)
	var recipe := game.record_recipe
	Trial.install(game, variant)
	var turns: Array[Dictionary] = []
	var buyer := Buyer.new()
	var policy: String = LINES[(seat - 1) % 3]
	while not game.over:
		game.start_round()
		for p: PlayerState in game.alive_players():
			buyer.take_turn(game, p, policy if p.id == 0 else LINES[p.id % 3])
			if p.id == 0:
				turns.append(
					{
						"turn": game.round_number,
						"tier": p.tier,
						"health": p.health,
						"armor": p.armor,
						"gold": p.gold,
						"acts": buyer.acts,
						"payload": RecordState.fight_players(game)[0]
					}
				)
		game.finish_round()
	var header := {"recipe": recipe, "build": build, "mode": "live", "seed": str(game.seed_value)}
	var metadata := {"label": policy, "player": "trial", "made": "local-trial"}
	var trace := GhostJson.encode(turns).sha256_text()
	var cut := GhostRunWriter._encode(header, trace, turns, game, metadata)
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
	if runs.size() != 7 or signature != Trial.identity(variant)["rules_hash"]:
		return null
	var flow := Practice.new()
	flow.content = content
	flow.game_seed = game_seed
	flow.session = content.new_async_session(game_seed, runs)
	if flow.session == null:
		return null
	Trial.install(flow.session, variant)
	return flow
