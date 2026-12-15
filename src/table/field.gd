extends RefCounted
## Keep the lineup for Play. Comparison games still generate local recordings.

const Practice := preload("res://src/table/practice_flow.gd")
const Live := preload("res://src/table/live_rivals.gd")
const Choice := preload("res://src/table/grove_choice.gd")
const Trial := preload("res://src/table/trial_recruit.gd")
const Buyer := preload("res://src/table/buyer.gd")
const MarketBuyer := preload("res://src/table/market_buyer.gd")
const ShiftBuyer := preload("res://src/table/shift_buyer.gd")
const GroveBuyer := preload("res://src/table/grove_field_buyer.gd")
const Understudy := preload("res://src/table/grove_understudy.gd")
const Procession := preload("res://src/table/grove_procession.gd")
const Formation := preload("res://src/table/grove_field_formation.gd")
const LINES: Array[String] = [Buyer.BOARD, Buyer.PAIRS, Buyer.LEVELS]
const GUIDED_SEED := 700
const FULL_SHIFT_SEED := 900
const MAX_WORKERS := 3
const DIFFERENT_RULES := "Cannot build practice opponents with different card rules."

var runs: Dictionary[int, GhostRun] = {}
var signature := ""
var source_seed := -1
var problem := ""
var _args: PackedStringArray
var _market: bool
var _live: bool
var _policies: Array[String] = []
var _workers: Array[Worker] = []
var _limit := 0
var _next_seat := 1
var _variant: String
var _build: Dictionary


class Worker:
	var thread := Thread.new()
	var stop := Semaphore.new()
	var cards: GameContent
	var seat: int


## Keep each table's settings through generation, serial fallback and retries.
## A comparison scene running alongside this one may use a different lineup.
func _init(
	args: PackedStringArray = OS.get_cmdline_user_args(), market: bool = false, live: bool = false
) -> void:
	_args = args.duplicate()
	_market = market
	_live = live


static func has_keepsakes(variant: String, field_seed: int) -> bool:
	return variant == Trial.SHIFT and field_seed not in [GUIDED_SEED, FULL_SHIFT_SEED]


## Play uses this seed only to shuffle the lineup. Recorded fields also reserve
## a block of seven opponent streams. --field 900 pins the old field.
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
static func lineup(
	variant: String, field_seed: int, args: PackedStringArray = OS.get_cmdline_user_args()
) -> Array[String]:
	var buyers: Array[String] = []
	for i: int in 7:
		buyers.append(LINES[i % LINES.size()])
	if variant != Trial.SHIFT or field_seed == GUIDED_SEED:
		return buyers
	buyers[3] = ShiftBuyer.LINE
	buyers[6] = ShiftBuyer.LINE
	if field_seed != FULL_SHIFT_SEED:
		buyers[4] = GroveBuyer.LINE
		# Replace one Relief or Levels buyer independently, before shuffling.
		# Unchanged opponents keep their original shop streams.
		if "--understudy" in args:
			buyers[6] = Understudy.POLICY
		if "--procession" in args:
			buyers[5] = Procession.POLICY
		Rng.derive(field_seed, "practice-seats").shuffle(buyers)
	return buyers


func generate(content: GameContent, variant: String, field_seed: int) -> String:
	if _live:
		prepare(variant, field_seed)
		advance(content)
		return problem
	cancel()
	for seat: int in range(1, 8):
		problem = add_run(content, variant, field_seed, seat)
		if not problem.is_empty():
			break
	return problem


## A single-threaded Web template can still report several logical CPUs.
## Use the existing one-seat-per-frame path for prepared practice games.
static func can_thread() -> bool:
	return not OS.has_feature("web") or OS.has_feature("threads")


## Only the launcher uses background work. Keep art and the cached build identity on
## the main thread. Each worker owns a separate library, registry and simulation.
func prepare(variant: String, field_seed: int, workers: int = MAX_WORKERS) -> void:
	cancel()
	problem = ""
	_next_seat = 1
	_variant = variant
	source_seed = field_seed
	if _market and variant != Trial.SHIFT:
		problem = DIFFERENT_RULES
		return
	if _live:
		if not _market or not has_keepsakes(variant, field_seed):
			problem = DIFFERENT_RULES
			return
		if field_seed < 0 or field_seed > Rng.MASK:
			problem = "Use --field with a non-negative 32-bit number."
			return
		_policies = lineup(variant, field_seed, _args)
		return
	_build = Trial.identity(variant, _args.has("--trail"), _market)
	signature = _build["rules_hash"]
	if can_thread():
		_limit = clampi(workers, 0, mini(MAX_WORKERS, OS.get_processor_count() >> 1))


func finished() -> bool:
	return not problem.is_empty() or (_policies.size() == 7 if _live else runs.size() == 7)


## The menu never waits. Unpaced headless scenes can wait for one completion per frame
## on the loading screen. Only the main thread validates and publishes the finished seats.
func advance(content: GameContent, foreground: bool = false) -> void:
	if _live:
		if not _policies.is_empty() and not Trial.compatible(content, _variant, _market):
			problem = DIFFERENT_RULES
			cancel()
		return
	if finished():
		return
	if not Trial.compatible(content, _variant, _market):
		problem = DIFFERENT_RULES
		cancel()
		return
	if _limit == 0:
		if foreground:
			problem = add_run(content, _variant, source_seed, runs.size() + 1)
		return
	var wait := foreground and _workers.size() == _limit and DisplayServer.get_name() == "headless"
	if _workers.size() < _limit and _next_seat <= 7:
		var fresh := Worker.new()
		fresh.cards = Trial.content_for(_variant, _market)
		_workers.append(fresh)
	for worker: Worker in _workers:
		if worker.thread.is_started():
			if worker.thread.is_alive() and not wait:
				continue
			var cut := CoreUtil.to_dict(worker.thread.wait_to_finish())
			wait = false
			problem = _load_run(content, worker.seat, cut)
			if not problem.is_empty():
				cancel()
				return
		if _next_seat <= 7:
			worker.seat = _next_seat
			var task := _cut.bind(
				worker.cards, _variant, source_seed, worker.seat, _build.duplicate(), worker.stop
			)
			if worker.thread.start(task) != OK:
				# No threads available. Start over on the normal serial path when requested.
				cancel()
				return
			_next_seat += 1
	if finished():
		_workers.clear()
		runs.sort()


func cancel() -> void:
	for worker: Worker in _workers:
		worker.stop.post()
	for worker: Worker in _workers:
		if worker.thread.is_started():
			worker.thread.wait_to_finish()
	_workers.clear()
	_limit = 0
	runs.clear()
	_policies.clear()


func add_run(content: GameContent, variant: String, field_seed: int, seat: int) -> String:
	if _live:
		return "Cannot add a recording to a live field."
	if not Trial.compatible(content, variant, _market):
		return DIFFERENT_RULES
	var build := Trial.identity(variant, _args.has("--trail"), _market)
	if runs.is_empty():
		source_seed = field_seed
		signature = build["rules_hash"]
	elif source_seed != field_seed or signature != build["rules_hash"]:
		return "Cannot mix practice fields or rules."
	return _load_run(content, seat, _cut(content, variant, field_seed, seat, build))


## Keep the old card pool and both pinned lineups on their original buyers.
func _ordinary_buyer() -> Buyer:
	if _market:
		return MarketBuyer.new()
	return Formation.new()


func _buyer_for(policy: String, keepsakes: bool) -> Buyer:
	match policy:
		ShiftBuyer.LINE:
			return Formation.Relief.new() if keepsakes else ShiftBuyer.new()
		GroveBuyer.LINE:
			return Formation.Compost.new()
		Procession.POLICY:
			return Procession.new()
		Understudy.POLICY:
			return Understudy.new()
		_:
			return _ordinary_buyer() if keepsakes else Buyer.new()


func _cut(
	content: GameContent,
	variant: String,
	field_seed: int,
	seat: int,
	build: Dictionary,
	stop: Semaphore = null
) -> Dictionary:
	if not Trial.compatible(content, variant, _market):
		return {"ok": false, "message": DIFFERENT_RULES}
	var game := content.new_session(field_seed + seat)
	var recipe := game.record_recipe
	Trial.install(game, variant, _args.has("--trail"))
	game.keep_fight_events = false
	var turns: Array[Dictionary] = []
	var buyer := Buyer.new()
	var policy := lineup(variant, field_seed, _args)[seat - 1]
	var recorded := _buyer_for(policy, has_keepsakes(variant, field_seed))
	# Once the recorded player is eliminated its placement and complete history are final.
	while not game.over and game.player(0).alive:
		if stop != null and stop.try_wait():
			return {}
		game.start_round()
		for p: PlayerState in game.alive_players():
			# Give the recorded buyer and its sparring partners the same opportunity.
			var pick := &""
			if game.round_number == Choice.TURN and has_keepsakes(variant, field_seed):
				pick = Choice.pick(game, p, Choice.offers(game, p))
				if not Choice.Keepsakes.grant(game, p, pick):
					return {
						"ok": false, "message": "Could not give a practice opponent its Keepsake."
					}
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
	return GhostRunWriter._encode(header, trace, turns, game, metadata)


func _load_run(content: GameContent, seat: int, cut: Dictionary) -> String:
	if not cut.get("ok", false):
		return str(cut.get("message", "Could not prepare a practice opponent."))
	var data: PackedByteArray = cut["bytes"]
	var parsed := GhostRun.parse(data, content.library, content.registry)
	if not parsed["ok"]:
		return str(parsed["message"])
	if parsed["info"]["rules_hash"] != signature:
		return "Incompatible practice field."
	runs[seat] = parsed["run"]
	return ""


func match_game(content: GameContent, variant: String, game_seed: int) -> Practice:
	if not Trial.compatible(content, variant, _market):
		return null
	var flow: Practice
	if _live:
		if _policies.size() != 7 or variant != _variant:
			return null
		var lobby := Live.new()
		for policy: String in _policies:
			lobby.add_rival(policy, _buyer_for(policy, true))
		flow = lobby
		flow.session = content.new_session(game_seed)
	else:
		if (
			runs.size() != 7
			or signature != Trial.identity(variant, _args.has("--trail"), _market)["rules_hash"]
		):
			return null
		flow = Practice.new()
		flow.session = content.new_async_session(game_seed, runs)
		if flow.session == null:
			return null
	flow.keepsakes_enabled = has_keepsakes(variant, source_seed)
	flow.content = content
	flow.game_seed = game_seed
	Trial.install(flow.session, variant, _args.has("--trail"))
	return flow
