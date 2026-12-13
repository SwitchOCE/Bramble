extends SceneTree
## Run one variant and seed range per invocation. See docs/design/shop-experiment.md.

const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Buyer := preload("res://tools/shop_trial/buyer.gd")
const CHECKPOINTS := [4, 8, 11]
const MATCHES := [
	[Buyer.BOARD, Buyer.LEVELS],
	[Buyer.PAIRS, Buyer.LEVELS],
	[Buyer.BOARD, Buyer.PAIRS],
	[Buyer.IMMEDIATE, Buyer.LEVELS],
	[Buyer.BOARD, Buyer.IMMEDIATE],
	[Buyer.HOARD, Buyer.PAIRS]
]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if (
		args.size() != 3
		or args[0] not in [Trial.CONTROL, Trial.VISITORS, Trial.STAMPED, Trial.SHIFT]
	):
		printerr("Expected variant, first seed and last seed.")
		quit(1)
		return
	var variant := args[0]
	var content := Trial.content_for(variant)
	for value: int in range(args[1].to_int(), args[2].to_int() + 1):
		var rows: Dictionary = {}
		var snapshots: Dictionary = {}
		for line: String in [Buyer.BOARD, Buyer.LEVELS, Buyer.PAIRS, Buyer.IMMEDIATE, Buyer.HOARD]:
			if variant == Trial.VISITORS and line == Buyer.HOARD:
				continue
			var history: Array[Dictionary] = []
			snapshots[line] = _grow(content, variant, value, line, history)
			rows[line] = history
		var table: Dictionary = {}
		var arena := content.new_session(value)
		for pair: Array in MATCHES:
			if not snapshots.has(pair[0]):
				continue
			var points: Array[float] = []
			for turn: int in CHECKPOINTS:
				var a: Dictionary = snapshots[pair[0]][turn]
				var b: Dictionary = snapshots[pair[1]][turn]
				points.append(score(arena, a, b))
			table["%s/%s" % pair] = points
		print(JSON.stringify({"mode": variant, "seed": value, "history": rows, "scores": table}))
	quit()


## A fixed levels-first sparring partner supplies real combat carry-over. Continue past lethal
## for independent board measurements only. Record the original health and lethal turn.
static func _grow(
	content: GameContent, variant: String, value: int, line: String, history: Array[Dictionary]
) -> Dictionary:
	var game := content.new_session(value)
	Trial.install(game, variant)
	var buyer := Buyer.new()
	var rival := Buyer.new()
	var saved: Dictionary = {}
	for turn: int in range(1, 12):
		game.round_number = turn
		for seat: int in 2:
			var p := game.player(seat)
			game.recruit.start_turn(p, p.last_fight_report)
			p.last_fight_report = null
		buyer.take_turn(game, game.player(0), line)
		rival.take_turn(game, game.player(1), Buyer.LEVELS)
		if turn in CHECKPOINTS:
			saved[turn] = RecordState.fight_players(game)[0]
		game._fight(0, 1)
		buyer.stats["health"] = game.player(0).health
		history.append(buyer.stats)
	return saved


static func score(arena: GameSession, first: Dictionary, second: Dictionary) -> float:
	var points := 0.0
	for reverse: bool in [false, true]:
		var a := arena.player(0)
		var b := arena.player(1)
		FightSnapshot.restore_player(second if reverse else first, a, arena, 0)
		FightSnapshot.restore_player(first if reverse else second, b, arena, GhostRun.UID_STRIDE)
		for fight_seed: int in range(201, 221):
			var fight := Combat.create(
				arena.geometry, arena.config, arena.registry, arena.library, fight_seed
			)
			var result := fight.run(
				[a.board, b.board], [0, 1], [a, b], [false, false], [a.hand, b.hand]
			)
			var winner: int = result["winner"]
			points += 0.5 if winner < 0 else float(winner == int(reverse))
	return points / 40.0
