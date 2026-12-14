extends "res://src/table/trial.gd"
## The ordinary game uses Trade Routes and seven distinct buyers. Only the study
## scene lets the caller opt into those features one at a time.


func _ready() -> void:
	# Stored fields and records use the earlier game's rules and persistence.
	for option: String in ["--ghost-field", "--ghost-store", "--replay-record"]:
		if option in _launch_args:
			get_tree().change_scene_to_file.call_deferred("res://src/main/main.tscn")
			return
	_launch_args.append_array(PackedStringArray(["--understudy", "--procession", "--trail"]))
	# Keep explicitly requested comparison fields on their original card pool.
	var field := Field.full_seed(0, _launch_args)
	_market = (
		not _launch_args.has("--trial") and field not in [Field.GUIDED_SEED, Field.FULL_SHIFT_SEED]
	)
	_turn = 1
	await super()
	print(READY_LINE)
