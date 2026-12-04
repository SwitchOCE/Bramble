extends RefCounted
## Rebuilds a game record up to the end of turn N - 1 for the buy screen to open at turn N
## (tools/record_at_turn/README.md). The screen's own controller then starts turn N through the
## game's flow, and the caller checks the state against the record's hash for that turn's start.
## Uses only the record replay the game ships (RecordReplay): no rules of its own.

## Only seat 0 is drawn: the game's screens draw GameFlow.HUMAN.
const SEAT: int = GameFlow.HUMAN


## {ok, message} on failure; on success {ok, flow, start_hash, turn, seat, turns}: the flow holds
## the session at the end of turn - 1, start_hash is the record's hash at turn's start, and turns
## lists every turn the seat had a buy screen in.
static func load_record(path: String, seat: int, turn: int, store_path: String = "") -> Dictionary:
	if seat != SEAT:
		return _fail(
			(
				"seat %d: only seat %d can be shown; the game's screens draw seat %d (GameFlow.HUMAN)"
				% [seat, SEAT, SEAT]
			)
		)
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _fail("cannot open the record %s" % path)
	var decoded: Dictionary = RecordReplay.decode(file.get_buffer(file.get_length()))
	if not CoreUtil.to_bool(decoded.get("ok", false)):
		return _fail(str(decoded.get("message", "cannot read the record")))
	var entries: Array[Dictionary] = decoded["entries"]
	var turns: Array[int] = seat_turns(entries, seat)
	var start: int = start_index(entries, turn)
	if start < 0 or not turns.has(turn):
		return _fail(
			(
				"seat %d has no buy screen at turn %d in this record; it has turns %s"
				% [seat, turn, turns]
			)
		)
	var header: Dictionary = entries[0]
	var recipe: Dictionary = CoreUtil.to_dict(header.get("recipe", {}))
	if recipe.get("kind") != "game":
		return _fail(
			"the record was not made by the game's content (recipe %s)" % recipe.get("kind")
		)
	var store: GhostStore = GhostStore.new(store_path) if store_path != "" else null
	var rebuilt: Dictionary = RecordReplay.rebuild(entries.slice(0, start), store)
	if not CoreUtil.to_bool(rebuilt.get("ok", false)):
		return _fail(str(rebuilt.get("message", "the record does not replay")))
	var paths := PackedStringArray()
	for folder: Variant in CoreUtil.to_array(recipe.get("paths", [])):
		paths.append(RecordReplay.content_folder(str(folder)))
	var content: GameContent = GameContent.load_folders(paths)
	if not content.errors.is_empty():
		return _fail("content failed to load: %s" % content.errors)
	var flow := GameFlow.new()
	flow.content = content
	flow.session = rebuilt["session"]
	flow.game_seed = str(header.get("seed", "0")).to_int()
	return {
		"ok": true,
		"flow": flow,
		"start_hash": str(entries[start].get("hash", "")),
		"turn": turn,
		"seat": seat,
		"turns": turns,
	}


## The index of turn's start entry, -1 when the record has none.
static func start_index(entries: Array[Dictionary], turn: int) -> int:
	for index: int in range(1, entries.size()):
		var entry: Dictionary = entries[index]
		if entry.get("op") == "start" and CoreUtil.to_int(entry.get("turn", -1)) == turn:
			return index
	return -1


## The turns the seat was in at its fight, so had a buy screen: the record's fight_boards.
static func seat_turns(entries: Array[Dictionary], seat: int) -> Array[int]:
	var out: Array[int] = []
	for entry: Dictionary in entries:
		if entry.get("op") != "fight_boards":
			continue
		for raw: Variant in CoreUtil.to_array(entry.get("players", [])):
			if CoreUtil.to_int(CoreUtil.to_dict(raw).get("id", -1)) == seat:
				out.append(CoreUtil.to_int(entry.get("turn", 0)))
	return out


static func _fail(message: String) -> Dictionary:
	return {"ok": false, "message": message}
