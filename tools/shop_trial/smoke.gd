extends SceneTree

const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Buyer := preload("res://tools/shop_trial/buyer.gd")
const Field := preload("res://tools/shop_trial/field.gd")


func _initialize() -> void:
	var content := GameContent.load_default()
	for variant: String in [Trial.CONTROL, Trial.VISITORS, Trial.STAMPED]:
		var field := Field.new()
		var problem := field.generate(content, variant, 700)
		if not problem.is_empty():
			printerr(problem)
			quit(1)
			return
		var other := Trial.CONTROL if variant == Trial.VISITORS else Trial.VISITORS
		assert(field.match_game(content, other, 101) == null)
		_spread(content, field)
		var flow := field.match_game(content, variant, 101)
		var buyer := Buyer.new()
		while not flow.is_over():
			flow.start_round()
			if flow.human_alive():
				buyer.take_turn(flow.session, flow.human(), Buyer.BOARD)
			flow.finish_round()
		assert(flow.session.record == null)
		assert(flow.save_player_run() == "")
		print(
			variant,
			" finished round ",
			flow.session.round_number,
			" place ",
			flow.human().placement
		)
	quit()


func _spread(content: GameContent, field: Field) -> void:
	var leaders: Array[String] = []
	var prevalence: Dictionary = {}
	for run: GhostRun in field.runs.values():
		var tribes: Dictionary = {}
		var held: Dictionary = {}
		for unit: Variant in run.payload_for_round(8)["board"]:
			if unit == null:
				continue
			var id := StringName(str(unit["def"]))
			held[id] = true
			for tribe: String in content.library.get_card(id).tribes:
				tribes[tribe] = CoreUtil.to_int(tribes.get(tribe, 0)) + 1
		for id: StringName in held:
			prevalence[id] = CoreUtil.to_int(prevalence.get(id, 0)) + 1
		var high: int = tribes.values().max()
		if tribes.values().count(high) == 1:
			var lead: String = tribes.find_key(high)
			if not leaders.has(lead):
				leaders.append(lead)
	var peak: int = prevalence.values().max()
	print("Turn 8: ", leaders, " highest prevalence ", peak, "/7 ", prevalence.find_key(peak))
	if leaders.size() < 3 or peak > 4:
		print("Stress test only")
