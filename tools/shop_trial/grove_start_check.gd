extends "res://tools/shop_trial/trial.gd"
## Run this scene directly with --headless --fixed-fps 15 -- --seed 100.
## Compare the real launcher against the serial fallback under the current rules.


func _ready() -> void:
	await super()
	_check.call_deferred()


func _check() -> void:
	_finish_read()
	await get_tree().process_frame
	await get_tree().process_frame
	assert(screen is Menu and _pending != null)
	var abandoned := _pending
	assert(abandoned.match_game(content, Trial.SHIFT, _pending_seed) == null)
	await _choose(Trial.SHIFT, Opening.RELIEF)
	assert(abandoned._workers.is_empty() and abandoned.runs.is_empty())
	assert(_pending == null and _active_field.source_seed == Field.GUIDED_SEED)
	assert((screen as TrialController).flow.session.round_number == Opening.RELIEF)

	show_start()
	await get_tree().process_frame
	await get_tree().process_frame
	var warming := _pending
	var reserved := _pending_seed
	assert(warming != null and warming._workers.size() <= Field.MAX_WORKERS)
	await _choose(Trial.SHIFT, 1)
	var session := (screen as TrialController).flow.session
	assert(session.seed_value == reserved and session.record == null)
	assert(session.round_number == 1 and session.runs.size() == 7)
	assert(_pending == null and _active_field == warming and warming._workers.is_empty())
	assert(warming.runs.keys() == range(1, 8))

	var serial := Field.new()
	serial.prepare(Trial.SHIFT, warming.source_seed, 0)
	serial.advance(content)
	assert(serial.runs.is_empty())
	for seat: int in range(1, 8):
		serial.advance(content, true)
		assert(serial.problem.is_empty() and serial.runs.size() == seat)
		var actual := session.runs[seat]
		var expected := serial.runs[seat]
		assert(actual.id == expected.id and actual.last_turn == expected.last_turn)
		for turn: int in range(1, expected.last_turn + 1):
			assert(actual.payload_for_round(turn) == expected.payload_for_round(turn))
	print("PASS: interrupted Play, guided shop, reserved seed and all seven serial histories.")
	get_tree().quit()
