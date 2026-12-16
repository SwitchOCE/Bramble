extends GutTest
## The game's sound (src/sound): which cues a fight step asks for, by the rules in Neon's table
## (assets/audio/cues.json); how the player picks takes and drops plays; that a real fight played
## through the fight screen asks for its hits; and that the rules core never refers to sound.
## Whether it sounds right is the owner's call (docs/AGENT-BLIND-SPOTS.md, section 8).

const CoreKit := preload("res://tests/core/core_kit.gd")
const SCREEN: PackedScene = preload("res://src/screens/fight/fight_screen.tscn")

const FIGHT_CUES: Array[String] = [
	"fight.lift",
	"fight.ability",
	"fight.hit.light",
	"fight.hit.medium",
	"fight.hit.heavy",
	"fight.hit.blocked",
	"fight.destroy",
	"fight.death",
	"fight.summon",
	"fight.trigger",
	"fight.win",
	"fight.lose",
	"fight.tie",
]

var _table: Dictionary


func before_all() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SoundPlayer.TABLE_PATH))
	assert_true(parsed is Dictionary, "the cue table reads")
	_table = parsed if parsed is Dictionary else {}


func after_each() -> void:
	# A headless run can end with the pause panel's volume preview still playing.
	for voice: Node in Sound.get_children():
		(voice as AudioStreamPlayer).stop()


func _splash(splashes: Array) -> Dictionary:
	return {"kind": "splash", "state": {"moment": {"splashes": splashes}}, "hold": 0.55}


func _hit(amount: int) -> Dictionary:
	return {"side": 0, "slot": 0, "amount": amount}


func _names(cues: Array[Dictionary]) -> Array[String]:
	var out: Array[String] = []
	for cue: Dictionary in cues:
		out.append(str(cue["cue"]))
	return out


func test_music_keeps_one_voice_outside_the_cue_pool() -> void:
	var player := SoundPlayer.new()
	add_child_autofree(player)
	player.start_music()
	var music: AudioStreamPlayer = player._music
	assert_not_null(music)
	if music == null:
		return
	var stream := music.stream as AudioStreamOggVorbis
	assert_true(stream.loop)
	assert_eq(stream.bar_beats, 4)
	assert_eq(stream.bpm, 80.0)
	assert_almost_eq(stream.get_length(), 32 * 4 * 60.0 / stream.bpm, 0.01)
	assert_eq(music.bus, SoundPlayer.BUS)
	assert_lt(music.volume_db, 0.0)
	assert_false(player._players.has(music))
	assert_true(music.playing)
	player.start_music()
	assert_same(player._music, music)
	assert_eq(player.get_child_count(), SoundPlayer.VOICES + 1)
	player.stop_music()
	assert_false(music.playing)
	assert_null(player._music)


func test_fight_loops_alternate_and_restore_the_live_shop_voice() -> void:
	var player := SoundPlayer.new()
	add_child_autofree(player)
	player.begin_fight(self, 1.05)
	var score := player.fight_score
	assert_null(score.voice, "no music in a silent replay")
	player.start_music()
	var shop := player._music
	var level := shop.volume_db
	player.begin_fight(self, 1.05)
	var first := score.voice.stream as AudioStreamOggVorbis
	assert_true(first.loop)
	assert_eq(first.bpm, 90.0)
	assert_eq(score.voice.bus, shop.bus)
	await wait_seconds(0.45)
	assert_almost_eq(shop.volume_linear, 0.0, 0.001)
	assert_true(shop.playing)
	var old := score.voice
	score.finish(self)
	player.begin_fight(player, 0.4)
	assert_true(old.playing)
	assert_gt(old.volume_linear, 0.0)
	score.finish(self)
	await wait_seconds(0.45)
	assert_false(is_instance_valid(old))
	var second := score.voice.stream as AudioStreamOggVorbis
	assert_true(second.loop)
	assert_eq(second.bpm, 108.0)
	assert_almost_eq(score.voice.volume_db, score.VOLUME_DB, 0.01)
	score.finish(player)
	await wait_seconds(0.45)
	assert_null(score.voice)
	assert_same(shop, player._music)
	assert_almost_eq(shop.volume_db, level, 0.01)
	player.stop_music()


func test_a_pickup_commits_no_impact_and_the_contact_keeps_its_take_across_weights() -> void:
	var player := SoundPlayer.new()
	add_child_autofree(player)
	player.keep_log = true
	player._rng.seed = 9
	var last := ""
	var seen := {}
	for i: int in 18:
		var amount: Array[int] = [3, 9, 18]
		var hit := _exchange(amount[i % 3], 3, 0)
		var spec: Dictionary = player.table["cues"][SoundCues.hit_cue(
			amount[i % 3], CoreUtil.to_dict(_table["hit_weights"])
		)]
		spec["min_gap_s"] = 0.0
		var take := player.approach(hit, 0.155)
		seen[take] = true
		assert_ne(take, last)
		assert_eq(player.heard.size(), i, "no pending strike")
		assert_eq(player._queued.size(), 0)
		if take.ends_with("/palm.wav"):
			assert_eq(player._voices_of("approach"), 0)
		else:
			assert_eq(player._voices_of("approach"), 1)
			assert_almost_eq(player._players[0].stream.get_length(), 0.155, 0.001)
		player.fight_cue(hit, 0.0, take)
		assert_eq(str(player.heard[i]["file"]), take)
		last = take
		for voice: AudioStreamPlayer in player._players:
			voice.stop()
	assert_eq(seen.size(), 3)


func test_staggered_cleave_stops_when_its_replay_skips_or_pauses() -> void:
	var player := SoundPlayer.new()
	add_child_autofree(player)
	var screen := Node.new()
	add_child_autofree(screen)
	screen.set_process(true)
	var cleave := {"kind": "hit", "splashes": [_hit(15), _hit(8), _hit(7)]}
	player.fight_cue(cleave, 0.0, "", screen)
	assert_eq(player._queued.size(), 2)
	player.cancel_staggers(self)
	assert_eq(player._queued.size(), 2)
	player.cancel_staggers(screen)
	assert_eq(player._queued.size(), 0)
	player.fight_cue(cleave, 0.0, "", screen)
	screen.set_process(false)
	player._process(0.016)
	assert_eq(player._queued.size(), 0)
	assert_eq(player._voices_of("fight.hit.medium"), 0)
	for voice: AudioStreamPlayer in player._players:
		voice.stop()


func test_every_hit_cue_the_rules_name_has_takes_that_load() -> void:
	var cues: Dictionary = _table["cues"]
	for cue_name: String in FIGHT_CUES:
		assert_true(cues.has(cue_name), cue_name)
		var spec: Dictionary = CoreUtil.to_dict(cues.get(cue_name, {}))
		var files: Array = CoreUtil.to_array(spec.get("files", []))
		# the round's end is one take; every cue that comes again and again has several
		assert_gt(
			files.size(), 0 if cue_name in ["fight.win", "fight.lose", "fight.tie"] else 1, cue_name
		)
		for file: Variant in files:
			assert_true(load(str(file)) is AudioStream, "%s loads" % file)


func test_hit_weight_follows_damage() -> void:
	var weights: Dictionary = _table["hit_weights"]
	assert_eq(SoundCues.hit_cue(1, weights), "fight.hit.light")
	assert_eq(SoundCues.hit_cue(4, weights), "fight.hit.light")
	assert_eq(SoundCues.hit_cue(5, weights), "fight.hit.medium")
	assert_eq(SoundCues.hit_cue(13, weights), "fight.hit.medium")
	assert_eq(SoundCues.hit_cue(14, weights), "fight.hit.heavy")
	assert_eq(SoundCues.hit_cue(0, weights), "fight.destroy", "a destroy")


func test_two_hits_at_once_play_the_heaviest_once() -> void:
	var cues: Array[Dictionary] = SoundCues.for_fight_step(_splash([_hit(3), _hit(9)]), _table)
	assert_eq(_names(cues), ["fight.hit.medium"])
	assert_eq(SoundPlayer._num(cues[0]["delay_s"]), 0.0)


func _exchange(dealt: int, taken: int, slot: int) -> Dictionary:
	var target := {"slot": slot, "amount": dealt, "taken": false}
	var recoil := {"slot": 0, "amount": taken, "taken": true}
	return {"kind": "hit", "splashes": [target, recoil]}


func test_a_small_attacker_tips_while_a_large_one_lands_flat() -> void:
	var small := SoundCues.for_fight_cue(_exchange(3, 9, 3), _table)[0]
	var large := SoundCues.for_fight_cue(_exchange(9, 3, 2), _table)[0]
	assert_eq(str(small["cue"]), "fight.hit.medium")
	assert_eq(str(large["cue"]), "fight.hit.medium")
	assert_eq(str(small["surface"]), "rim")
	assert_eq(str(large["surface"]), "face")
	assert_eq(CoreUtil.to_int(small["slot"]), 3, "the target, even when the attacker takes more")
	assert_lt(SoundPlayer._num(small["gain_db"]), SoundPlayer._num(large["gain_db"]))
	var heavy := SoundCues.for_fight_cue(_exchange(4, 18, 4), _table)[0]
	assert_eq(str(heavy["surface"]), "rim")
	assert_eq(str(heavy["cue"]), "fight.hit.heavy")
	assert_eq(SoundPlayer._num(heavy["gain_db"]), 0.0, "the heavy keeps its punch")


func test_the_exchange_shapes_the_knock_even_with_no_random_variation() -> void:
	var player := SoundPlayer.new()
	add_child_autofree(player)
	for weight: String in ["light", "medium", "heavy"]:
		var spec: Dictionary = player.table["cues"]["fight.hit." + weight]
		spec["pitch"] = [1.0, 1.0]
		spec["gain_jitter_db"] = 0.0
		spec["min_gap_s"] = 0.0
	var voice := player._players[0]
	# Two exchanges from the same run with the same medium cue, followed by a payoff.
	player.fight_cue(_exchange(5, 6, 0))
	var glance := voice.pitch_scale
	var quiet := voice.volume_db
	voice.stop()
	player.fight_cue(_exchange(6, 5, 0))
	assert_lt(voice.pitch_scale, glance)
	assert_gt(voice.volume_db, quiet)
	voice.stop()
	player.fight_cue(_exchange(13, 6, 0))
	assert_lt(voice.pitch_scale, 1.0)
	assert_gt(voice.volume_db, SoundPlayer._num(_table["cues"]["fight.hit.medium"]["volume_db"]))
	voice.stop()
	player.fight_cue(_exchange(3, 3, 0))
	assert_gt(voice.pitch_scale, 1.0)
	assert_lt(voice.volume_db, 0.0)
	voice.stop()
	player.fight_cue(_exchange(4, 18, 0))
	assert_eq(voice.pitch_scale, 1.0)
	assert_eq(voice.volume_db, SoundPlayer._num(_table["cues"]["fight.hit.heavy"]["volume_db"]))
	voice.stop()


func test_the_target_steers_the_pooled_voice_then_releases_it() -> void:
	var player := SoundPlayer.new()
	add_child_autofree(player)
	player.keep_log = true
	player.fight_cue(_exchange(4, 12, 3))
	var voice := player._players[0]
	assert_eq(voice.bus, SoundPlayer.RIGHT)
	var take := str(player.heard[0]["file"]).get_file()
	assert_true(take in ["riffle.wav", "palm.wav", "flick.wav"], "card contact")
	voice.stop()
	player.fight_cue(_exchange(18, 4, 4))
	assert_eq(voice.bus, SoundPlayer.LEFT)
	for side: StringName in [SoundPlayer.LEFT, SoundPlayer.RIGHT]:
		var bus := AudioServer.get_bus_index(side)
		assert_eq(AudioServer.get_bus_send(bus), SoundPlayer.BUS)
		assert_true(AudioServer.get_bus_effect(bus, 0) is AudioEffectPanner)
	voice.stop()
	player.play("fight.summon")
	assert_eq(voice.bus, SoundPlayer.BUS)
	voice.stop()


func test_a_hit_and_a_block_play_the_hit_then_the_block() -> void:
	var blocked: Dictionary = {"side": 1, "slot": 0, "amount": 0, "blocked": true}
	var cues: Array[Dictionary] = SoundCues.for_fight_step(_splash([_hit(20), blocked]), _table)
	assert_eq(_names(cues), ["fight.hit.heavy", "fight.hit.blocked"])
	assert_almost_eq(SoundPlayer._num(cues[1]["delay_s"]), 0.015, 0.0001)
	assert_almost_eq(SoundPlayer._num(cues[1]["gain_db"]), -3.0, 0.0001)
	var only: Array[Dictionary] = SoundCues.for_fight_step(_splash([blocked]), _table)
	assert_eq(_names(only), ["fight.hit.blocked"])


func test_a_cleave_plays_at_most_three_staggered_heaviest_first() -> void:
	var step: Dictionary = _splash([_hit(2), _hit(30), _hit(7), _hit(1), _hit(8)])
	var cues: Array[Dictionary] = SoundCues.for_fight_step(step, _table)
	assert_eq(_names(cues), ["fight.hit.heavy", "fight.hit.medium", "fight.hit.medium"])
	assert_almost_eq(SoundPlayer._num(cues[1]["delay_s"]), 0.028, 0.0001)
	assert_almost_eq(SoundPlayer._num(cues[2]["gain_db"]), -7.0, 0.0001)


func test_a_destroy_outranks_a_hit_beside_it() -> void:
	var destroyed: Dictionary = {"side": 1, "slot": 0, "amount": 0}
	var cues: Array[Dictionary] = SoundCues.for_fight_step(_splash([_hit(9), destroyed]), _table)
	assert_eq(_names(cues), ["fight.destroy"])


func _boards(uids: Array) -> Dictionary:
	var row: Array = []
	for uid: int in uids:
		row.append({"uid": uid})
	return {"state": {"boards": [row, []], "moment": {}}, "kind": "", "hold": 0.3}


func test_deaths_play_once_or_two_staggered_never_a_pile() -> void:
	var before: Dictionary = _boards([1, 2, 3, 4])
	var one: Dictionary = _boards([1, 2, 3])
	one["kind"] = "death"
	assert_eq(_names(SoundCues.for_fight_step(one, _table, before)), ["fight.death"])
	var three: Dictionary = _boards([4])
	three["kind"] = "death"
	var cues: Array[Dictionary] = SoundCues.for_fight_step(three, _table, before)
	assert_eq(_names(cues), ["fight.death", "fight.death"])
	assert_almost_eq(SoundPlayer._num(cues[1]["delay_s"]), 0.055, 0.0001)
	assert_almost_eq(SoundPlayer._num(cues[1]["gain_db"]), -4.5, 0.0001)


func test_summons_and_triggers_sound_and_changes_stay_silent() -> void:
	var step: Dictionary = {"kind": "summon", "state": {"moment": {}}, "hold": 0.3}
	assert_eq(_names(SoundCues.for_fight_step(step, _table)), ["fight.summon"])
	step["kind"] = "trigger"
	assert_eq(_names(SoundCues.for_fight_step(step, _table)), ["fight.trigger"])
	for kind: String in ["", "change"]:
		step["kind"] = kind
		assert_eq(SoundCues.for_fight_step(step, _table).size(), 0, kind)


func test_the_result_plays_win_lose_or_tie_for_your_side_once() -> void:
	var cases: Dictionary = {0: "fight.win", 1: "fight.lose", -1: "fight.tie"}
	for winner: int in cases:
		var step: Dictionary = {
			"kind": "",
			"hold": 2.0,
			"state": {"you_side": 0, "moment": {"result": {"winner": winner, "damage": 3}}},
		}
		assert_eq(_names(SoundCues.for_fight_step(step, _table)), [str(cases[winner])])
		assert_eq(SoundCues.for_fight_step(step, _table, step).size(), 0, "not twice")


func test_takes_never_repeat_back_to_back_and_missing_cues_stay_silent() -> void:
	var player: SoundPlayer = SoundPlayer.new()
	player.keep_log = true
	add_child_autofree(player)
	# no gap between starts in this test: each play is a separate moment
	var cues: Dictionary = player.table["cues"]
	var medium: Dictionary = cues["fight.hit.medium"]
	medium["min_gap_s"] = 0.0
	medium["max_voices"] = 99
	var last: String = ""
	for i: int in 20:
		# headless sound never finishes on its own: free the voices as time would
		for voice: Node in player.get_children():
			(voice as AudioStreamPlayer).stop()
		player.play("fight.hit.medium")
		var entry: Dictionary = player.heard[player.heard.size() - 1]
		assert_eq(str(entry["dropped"]), "", "played")
		assert_ne(str(entry["file"]), last, "a new take each time")
		last = str(entry["file"])
	player.play("fight.no_such_cue")
	assert_eq(str(player.heard[player.heard.size() - 1]["dropped"]), "missing")


func test_a_second_start_inside_the_gap_is_dropped() -> void:
	var player: SoundPlayer = SoundPlayer.new()
	player.keep_log = true
	add_child_autofree(player)
	player.play("fight.hit.heavy")
	player.play("fight.hit.heavy")
	assert_eq(str(player.heard[0]["dropped"]), "")
	assert_eq(str(player.heard[1]["dropped"]), "gap", "the same cue twice in one moment")


func test_a_lift_only_sounds_in_the_space_between_events() -> void:
	var cues: Array[Dictionary] = [{"frame": 17}, {"frame": 40}]
	assert_true(SoundCues.lift_fits(30, 1.0, cues, 1))
	assert_false(SoundCues.lift_fits(20, 1.0, cues, 1), "still hearing the previous cue")
	assert_false(SoundCues.lift_fits(30, 1.5, cues, 1), "next cue too close at FAST")
	assert_false(SoundCues.lift_fits(30, 2.0, [], 0), "double speed")
	var plan := FightTimeline.new()
	var attack := {"lift": 30, "launch": -1}
	assert_false(SoundCues.audible_lift(attack, plan, 0, 30.0, 1.0), "unstruck")
	attack["launch"] = 56
	assert_false(SoundCues.audible_lift(attack, plan, 0, 45.0, 1.0), "jumped past lift")
	assert_true(SoundCues.audible_lift(attack, plan, 0, 31.0, 1.0))


func test_ability_damage_has_its_own_voice_and_grows_with_each_hit() -> void:
	# The Eighth Plague's first and fifth hits in One Bad Apple. Ordinary melee damage
	# of those same amounts retains the two original weights, even from the same source.
	var plan := FightTimeline.new()
	for n: int in 5:
		var event := {"type": "damage", "uid": 8, "source_uid": 6, "amount": n + 1}
		event["from_attack"] = false
		plan._burst(event, 12 * n, false)
		event["from_attack"] = true
		plan._burst(event, 60 + 12 * n, false)
	plan._burst({"type": "prevented", "from_attack": false}, 140, true)
	plan._burst({"type": "destroy", "from_attack": false}, 150, false)
	plan._burst({"type": "damage", "amount": 1}, 160, false)
	plan._make_cues()
	var names: Array[String] = []
	var previous: float = -INF
	for cue: Dictionary in plan.cues:
		var asked := SoundCues.for_fight_cue(cue, _table)
		assert_eq(asked.size(), 1)
		if names.size() < 5:
			var gain: float = SoundPlayer._num(asked[0]["gain_db"])
			assert_gt(gain, previous)
			previous = gain
		names.append_array(_names(asked))
	assert_eq(names.count("fight.ability"), 5)
	assert_eq(names.count("fight.hit.light"), 5)
	assert_eq(names.count("fight.hit.medium"), 1)
	assert_eq(names.count("fight.hit.blocked"), 1)
	assert_eq(names.count("fight.destroy"), 1)
	var pair: Array[Dictionary] = [{"kind": "trigger", "frame": -12}, plan.cues[0]]
	assert_eq(SoundCues.accent_gain(pair, 0, 1.0), -INF, "only the pluck")
	pair[0]["frame"] = 48
	pair[1] = plan.cues[5]
	assert_eq(SoundCues.accent_gain(pair, 0, 1.0), 0.0, "ordinary attack after trigger")


func test_a_trigger_beside_a_fall_yields_and_the_next_fall_is_quieter() -> void:
	var cues: Array[Dictionary] = [
		{"kind": "death", "frame": 217},
		{"kind": "trigger", "frame": 220},
		{"kind": "death", "frame": 227},
		{"kind": "trigger", "frame": 245},
	]
	assert_eq(SoundCues.accent_gain(cues, 0, 1.0), 0.0)
	assert_eq(SoundCues.accent_gain(cues, 1, 1.0), -INF)
	assert_eq(SoundCues.accent_gain(cues, 2, 1.0), -6.0)
	assert_eq(SoundCues.accent_gain(cues, 3, 1.0), 0.0)
	var player := SoundPlayer.new()
	add_child_autofree(player)
	player.keep_log = true
	player.fight_cue(cues[1], SoundCues.accent_gain(cues, 1, 1.0))
	assert_eq(str(player.heard[0]["dropped"]), "masked")
	assert_eq(player._voices_of("fight.trigger"), 0)


func test_a_real_fight_through_the_screen_asks_for_its_cues() -> void:
	var content: GameContent = GameContent.load_default()
	if content.tribe_name("badger") == "" or content.tribe_name("mouse") == "":
		pass_test("no badger or mouse folder")
		return
	var flow: GameFlow = FlowFixture.live(content, 11)
	flow.start_round()
	var session: GameSession = flow.session
	CoreKit.put(session, flow.human(), "armsbearer", 0)
	var them: PlayerState = session.player(session.opponent_of(GameFlow.HUMAN))
	CoreKit.put(session, them, "bell-ringer", 0)
	CoreKit.put(session, them, "hedgerow-scout", 1)
	them.turn_ended = true
	var record: Dictionary = flow.finish_round()
	var replay: FightReplay = FightReplay.build(
		ViewAdapter.fight_base(flow, record),
		CoreUtil.to_array(record["events"]),
		ViewAdapter.catalog(content),
		CoreUtil.to_int(record["damage"])
	)
	# every cue each step should ask for, in order, from the step itself
	var expected: Array[String] = []
	var before: Dictionary = {}
	for step: Dictionary in replay.steps:
		expected.append_array(_names(SoundCues.for_fight_step(step, _table, before)))
		before = step
	assert_gt(expected.size(), 0, "the fight has hits")
	assert_has(expected, "fight.death", "units die")
	assert_eq(
		expected.count("fight.win") + expected.count("fight.lose") + expected.count("fight.tie"),
		1,
		"one result"
	)
	Sound.keep_log = true
	Sound.heard.clear()
	var screen: FightScreen = SCREEN.instantiate()
	add_child_autofree(screen)
	screen.play(replay)
	for _guard: int in 2000:
		if not screen.is_playing():
			break
		screen._process(0.1)
	# staggered cues start a moment later
	await wait_seconds(0.2)
	Sound.keep_log = false
	var asked: Array[String] = []
	for entry: Dictionary in Sound.heard:
		asked.append(str(entry["cue"]))
	# Each of the two attacks has space for a lift. Skip must never play either.
	expected.append_array(["fight.lift", "fight.lift"])
	# staggered cues land after the steps that follow them, so compare as sets with counts
	asked.sort()
	expected.sort()
	assert_eq(asked, expected, "the log holds exactly the cues the fight's steps call for")
	Sound.heard.clear()
	Sound.keep_log = true
	screen.play(replay)
	var first_contact := CoreUtil.to_int(replay.plan.attacks[0]["contact"])
	screen._process((first_contact - 8.0) / 60.0)
	screen._process(1.0 / 60.0)
	assert_ne(screen._audio._prepared_take, "")
	Sound.heard.clear()
	screen.skip()
	assert_eq(screen._audio._prepared_take, "")
	screen._process(0.1)
	Sound.keep_log = false
	assert_eq(Sound.heard.size(), 1)
	assert_eq(str(Sound.heard[0]["cue"]), "fight.lose")
	Sound.heard.clear()
	await get_tree().process_frame


func test_the_rules_core_never_refers_to_sound() -> void:
	var found: PackedStringArray = []
	_scan("res://src/core", found)
	assert_eq(found, PackedStringArray(), "rules files that mention sound")


func _scan(dir: String, found: PackedStringArray) -> void:
	for file: String in DirAccess.get_files_at(dir):
		if not file.ends_with(".gd"):
			continue
		var text: String = FileAccess.get_file_as_string(dir.path_join(file))
		for word: String in ["Sound", "AudioStream", "AudioServer", "src/sound"]:
			if text.contains(word):
				found.append("%s: %s" % [dir.path_join(file), word])
	for sub: String in DirAccess.get_directories_at(dir):
		_scan(dir.path_join(sub), found)


func test_the_pause_panel_sets_volume_and_mute_and_they_reach_the_bus() -> void:
	GameSettings.forget()
	var panel: PausePanel = PausePanel.new()
	add_child_autofree(panel)
	var bus: int = AudioServer.get_bus_index(SoundPlayer.BUS)
	assert_gte(bus, 0, "the sound bus exists")
	panel.set_muted(true)
	assert_true(GameSettings.muted())
	assert_true(AudioServer.is_bus_mute(bus), "muted")
	var mute: Node = panel.find_child("Button_Mute", true, false)
	assert_not_null(mute.get_node_or_null("Lit"), "Mute lit")
	panel.set_volume(0.5)
	assert_false(GameSettings.muted(), "moving the volume unmutes")
	assert_false(AudioServer.is_bus_mute(bus))
	assert_null(mute.get_node_or_null("Lit"), "Mute not lit")
	assert_almost_eq(AudioServer.get_bus_volume_db(bus), linear_to_db(0.5), 0.01)
	GameSettings.forget()
	assert_almost_eq(GameSettings.volume(), 0.5, 0.0001, "saved")
	panel.set_volume(GameSettings.DEFAULT_VOLUME)
	await get_tree().process_frame
