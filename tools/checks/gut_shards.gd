extends SceneTree
## Writes one GUT config per shard. Reuse GUT's discovery so newly added suites are
## included under the same directory, prefix, and suffix rules as in a serial run.

const LONG_SUITE: String = "res://tests/game/test_tribe_games.gd"


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 2 or args[1].to_int() < 1:
		printerr("gut_shards: expected an output folder and a positive shard count")
		quit(1)
		return
	var config: Dictionary = CoreUtil.to_dict(
		JSON.parse_string(FileAccess.get_file_as_string("res://.gutconfig.json"))
	)
	var scripts: Array[String] = _discover(config)
	if scripts.is_empty():
		printerr("gut_shards: no test scripts found")
		quit(1)
		return

	var groups: Array[Array] = _partition(scripts, mini(args[1].to_int(), scripts.size()))
	config["dirs"] = []
	for index: int in groups.size():
		config["tests"] = groups[index]
		var path: String = args[0].path_join("shard-%d.json" % (index + 1))
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if file == null or not file.store_string(JSON.stringify(config, "  ")):
			printerr("gut_shards: cannot write %s" % path)
			quit(1)
			return
	print("gut_shards: %d scripts across %d shards" % [scripts.size(), groups.size()])
	quit()


func _discover(config: Dictionary) -> Array[String]:
	var gut := GutMain.new()
	gut.include_subdirectories = CoreUtil.to_bool(config.get("include_subdirs", false))
	var prefix: String = str(config.get("prefix", "test_"))
	var suffix: String = str(config.get("suffix", ".gd"))
	var paths: Dictionary[String, bool] = {}
	for search_dir: String in CoreUtil.to_array(config.get("dirs", [])):
		if search_dir.is_empty():
			continue
		if DirAccess.open(search_dir) == null:
			push_error("gut_shards: cannot open test directory %s" % search_dir)
			gut.free()
			return []
		# _get_files is GUT's own discovery, before it loads or runs any test script.
		var files: Array = CoreUtil.to_array(gut.call("_get_files", search_dir, prefix, suffix))
		for path: String in files:
			paths[path] = true
	gut.free()
	for path: String in CoreUtil.to_array(config.get("tests", [])):
		paths[path] = true
	return paths.keys()


func _partition(scripts: Array[String], jobs: int) -> Array[Array]:
	var groups: Array[Array] = []
	for _index: int in jobs:
		groups.append([])
	var first_shared_shard: int = 0
	var shared: Array[String] = scripts
	# Give the longest suite a shard of its own.
	if jobs > 1 and scripts.has(LONG_SUITE):
		groups[0].append(LONG_SUITE)
		first_shared_shard = 1
		shared = scripts.duplicate()
		shared.erase(LONG_SUITE)
	for index: int in shared.size():
		groups[first_shared_shard + index % (jobs - first_shared_shard)].append(shared[index])
	return groups
