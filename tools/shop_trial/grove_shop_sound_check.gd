extends Node
## Real shop inputs, including a rejected purchase, an instant triple and a Keepsake.
## Inspect each player immediately. A headless audio driver needn't advance in step with frames.

const Game := preload("res://src/table/trial_controller.gd")
const Practice := preload("res://src/table/practice_flow.gd")
const Trial := preload("res://src/table/trial_recruit.gd")

var _game: Game
var _screen: RecruitScreen


func _ready() -> void:
	_run.call_deferred()


func _practice() -> Practice:
	var flow := Practice.new()
	flow.content = Trial.content_for(Trial.SHIFT)
	flow.game_seed = 100
	flow.session = flow.content.new_session(flow.game_seed)
	Trial.install(flow.session, Trial.SHIFT)
	flow.keepsakes_enabled = true
	return flow


func _start(flow: Practice) -> void:
	_game = Game.new()
	add_child(_game)
	_game.start(flow)
	_screen = _game.recruit
	_screen.settle()
	assert(_game._shop_sound._clips.is_empty())
	_expect("")


func _mix(muted: bool, volume: float) -> void:
	GameSettings.set_muted(muted, false)
	GameSettings.set_volume(volume, false)
	Sound.apply_settings()
	var bus := AudioServer.get_bus_index(&"Sfx")
	assert(bus >= 0 and AudioServer.is_bus_mute(bus) == (muted or volume == 0.0))
	if volume > 0.0:
		assert(is_equal_approx(AudioServer.get_bus_volume_db(bus), linear_to_db(volume)))


func _expect(cue: String, count := 1, stop := true) -> void:
	var sound := _game._shop_sound
	var starts := 0
	for voice: AudioStreamPlayer in sound._voices:
		assert(voice.bus == &"Sfx")
		if voice.stream == null:
			continue
		starts += 1
		assert(voice.playing and voice.stream.resource_name == cue, cue)
		assert(sound._clips.find_key(voice.stream) != null)
		var wav := voice.stream as AudioStreamWAV
		assert(wav.mix_rate == 48000 and wav.get_length() > 0 and wav.get_length() < 1.5)
		assert(wav.format == AudioStreamWAV.FORMAT_16_BITS and not wav.stereo)
		if stop:
			voice.stop()
			voice.stream = null
	assert(starts == (0 if cue == "" else count), "Expected '%s', heard %d sounds" % [cue, starts])
	_screen.settle()


func _run() -> void:
	GameSettings.set_drop_by_middle(false, false)
	_mix(false, 0.4)
	await _shop_cast()
	var flow := _practice()
	_start(flow)
	var me := flow.human()
	var offer := _center("shop", 0)
	_move(offer)
	_expect("")
	_button(offer, true, true)
	_button(offer, false)
	assert(me.hand.size() == 1)
	_expect("buy")
	_game.request({"type": "buy", "index": 0})
	_expect("")
	var hand := _screen.node_for("hand", 0)
	_drag(hand.position + Vector2(hand.size.x * 0.5, 45), _center("slot", 1))
	_expect("place")
	_drag(_center("shop", 1), _center("slot", 5))
	assert(me.board_count() == 2)
	_expect("board")
	_drag(_center("board", 1), _center("slot", 2))
	_expect("move")
	_drag(_center("board", 2), offer)
	assert(me.board_count() == 1)
	_expect("sell")
	me.gold = 50
	_game._show_recruit("")
	_expect("")
	_click(L1Layout.rect("shop.freeze").get_center())
	assert(me.frozen)
	_expect("freeze")
	_click(L1Layout.rect("shop.freeze").get_center())
	assert(not me.frozen)
	_expect("thaw")
	_click(L1Layout.rect("shop.refresh").get_center())
	_expect("refresh")
	_click(L1Layout.rect("shop.tier").get_center())
	assert(me.tier == 2)
	_expect("upgrade")
	_quiet_moves(me)
	_burst(flow)
	_triple(flow)
	await close_match(_game)
	await _keepsake_and_retry()
	print("PASS: shop gestures, Sharpen, refusals, rapid moves, rewards, Sfx, retry and disposal.")
	get_tree().quit()


func _shop_cast() -> void:
	var flow := _practice()
	_start(flow)
	var me := flow.human()
	_drag(_center("shop", 0), _center("slot", 1))
	_expect("board")
	var first := _center("spell", 0)
	_button(first, true, true)
	_button(first, false)
	_expect("buy")
	var spare := me.hand[0]
	assert(spare.def.id == &"sp_sharpen" and me.shop_spells[1] == spare.def.id)
	var fighter := me.board[1]
	var attack := fighter.attack()
	var health := fighter.health()
	var gold := me.gold
	var uid := flow.session._next_uid
	var shown := _screen.shown_count()
	var offer := _center("spell", 1)
	var target := _center("board", 1)
	var empty := _center("slot", 0)
	_move(offer)
	_button(offer, true)
	_move(target)
	assert(_screen.node_for("board", 1).has_node("Lit"))
	var bonus := _screen._board._drop_preview as GlassText
	assert(bonus.words == "+2/+2" and bonus.get_parent() == _screen.node_for("board", 1))
	_move(empty)
	assert(_screen._board._drop_preview == null)
	_button(empty, false)
	_expect("")
	assert(flow.turns[0].size() == 2 and flow.session._next_uid == uid)
	assert(me.gold == gold and me.shop_spells[1] == spare.def.id and me.hand == [spare])
	# Grip near the bottom and release just below the fighter. The middle still hits.
	GameSettings.set_drop_by_middle(true, false)
	var low := target + Vector2(0, _screen.card_box().y * 0.5 + 4)
	_drag(offer + Vector2(0, 36), low)
	GameSettings.set_drop_by_middle(false, false)
	_expect("move")
	assert(_screen.shown_count() == shown + 1 and _screen._board._drop_preview == null)
	assert(me.gold == gold - 1 and me.shop_spells[1] == PlayerState.NO_CARD)
	assert(me.hand == [spare] and flow.session._next_uid == uid + 1)
	assert(fighter.attack() == attack + 2 and fighter.health() == health + 2)
	assert(flow.turns[0].size() == 4)
	assert(flow.turns[0][2] == {"type": "buy", "spell": true, "index": 1})
	assert(flow.turns[0][3] == {"type": "play", "hand": 1, "target": fighter.uid, "slot": -1})
	await close_match(_game)
	flow.finish_round()
	flow.start_round()
	var retry := _practice()
	assert(retry.repeat_before(flow.turns, 2).is_empty())
	_start(retry)
	assert(ViewAdapter.recruit_state(retry) == ViewAdapter.recruit_state(flow))
	_other_spells(retry)
	await close_match(_game)


func _other_spells(flow: Practice) -> void:
	var me := flow.human()
	var spells: Array[StringName] = [&"sp_seek", &"sp_forage", Game.ShiftSpells.ID]
	if flow.content.library.has(Trial.Graft.ID):
		spells.append(Trial.Graft.ID)
	me.gold = 50
	for id: StringName in spells:
		me.shop_spells[0] = id
		_game._show_recruit("")
		_screen.settle()
		_drag(_center("spell", 0), _center("board", 1))
		_expect("buy")
		assert(me.hand[-1].def.id == id and not _screen.is_discovering())
	me.shop_spells[0] = &"sp_sharpen"
	me.gold = 0
	_refused_cast(flow, "not enough gold")
	me.gold = 50
	var spell := flow.session.library.get_card(&"sp_sharpen")
	while me.hand.size() < flow.session.rules.hand_limit(me):
		me.hand.append(flow.session.new_unit(spell, false))
	_refused_cast(flow, "hand is full")


func _refused_cast(flow: Practice, reason: String) -> void:
	_game._show_recruit("")
	_screen.settle()
	var before := ViewAdapter.recruit_state(flow)
	var count := flow.turns[-1].size()
	var offer := _center("spell", 0)
	var target := _center("board", 1)
	_move(offer)
	_button(offer, true)
	_move(target)
	assert(not _screen.node_for("board", 1).has_node("Lit"))
	assert(_screen._board._drop_preview == null)
	_button(target, false)
	_expect("")
	assert(_screen.state.message == reason and flow.turns[-1].size() == count)
	assert(ViewAdapter.recruit_state(flow) == before)


func _quiet_moves(me: PlayerState) -> void:
	_mix(true, 0.4)
	_drag(_center("board", 5), _center("slot", 0))
	assert(me.board[0] != null)
	_expect("")
	_mix(false, 0.0)
	_drag(_center("board", 0), _center("slot", 1))
	assert(me.board[1] != null)
	_expect("")
	_mix(false, 0.7)
	_game.autoplay = true
	_game.request({"type": "move", "from": 1, "to": 2})
	assert(me.board[2] != null)
	_expect("")
	_game.autoplay = false


func _burst(flow: Practice) -> void:
	# Every legal move gets a fresh take, even within a single frame.
	var voices := _game._shop_sound._voices
	var previous: AudioStream = null
	var before := flow.turns[0].size()
	for i: int in 6:
		_game.request({"type": "move", "from": 2 + i % 2, "to": 3 - i % 2})
		assert(voices[-1].playing and voices[-1].stream != previous)
		previous = voices[-1].stream
	assert(flow.turns[0].size() == before + 6)
	_expect("move", 3)
	# Keep the tier melody underneath a quick rearrangement.
	_game.request({"type": "upgrade"})
	var reward := voices[-1]
	assert(reward.stream.resource_name == "upgrade")
	for i: int in 4:
		_game.request({"type": "move", "from": 2 + i % 2, "to": 3 - i % 2})
	assert(reward.playing and reward.stream.resource_name == "upgrade")
	reward.stop()
	reward.stream = null
	_expect("move", 2)
	_game.request({"type": "to_hand", "slot": 2})
	_expect("move")
	_game.request({"type": "play", "hand": 0, "slot": 2})
	_expect("place")


func _triple(flow: Practice) -> void:
	var me := flow.human()
	var soldier := flow.session.library.get_card(&"hedge-knight")
	me.place(flow.session.new_unit(soldier, false), 0)
	me.place(flow.session.new_unit(soldier, false), 1)
	me.shop_units[2] = soldier.id
	_game._show_recruit("")
	_screen.settle()
	_drag(_center("shop", 2), _center("slot", 3))
	assert(me.hand[0].golden)
	_expect("triple")
	_game._show_recruit("")
	_expect("")
	_game.request({"type": "play", "hand": 1, "slot": -1})
	_expect("move")
	_game.request({"type": "pick", "index": 0})
	_expect("move")


func _keepsake_and_retry() -> void:
	var flow := _practice()
	for i: int in 4:
		flow.start_round()
		if i == 0:
			assert(flow.act({"type": "buy", "index": 0}).is_empty())
		flow.finish_round()
	_start(flow)
	var id := flow.keepsake_offers()[0]
	var choice := _game._keepsakes._choice
	var button := choice.find_child("Button_" + String(id), true, false) as Control
	_click(button.get_global_rect().get_center())
	assert(Practice.Choice.Keepsakes.chosen(flow.human()) == id)
	# Leave this cue playing through the rejected repeat and the match change.
	_expect("keepsake", 1, false)
	_game.request({"type": "keepsake", "id": id})
	_expect("keepsake", 1, false)
	await close_match(_game)
	flow.finish_round()
	flow.start_round()
	var retry := _practice()
	assert(retry.repeat_before(flow.turns, 6).is_empty())
	_start(retry)
	assert(Practice.Choice.Keepsakes.chosen(retry.human()) == id)
	_click(L1Layout.rect("shop.refresh").get_center())
	_expect("refresh", 1, false)
	await close_match(_game)


## Match Main._swap while a gesture or the room may still be playing. The audio
## thread can hold the last references for a mix after the scene's nodes have gone.
static func close_match(game: Game) -> void:
	var tree := game.get_tree()
	var sound := game._shop_sound
	var ids: Array[int] = [sound.get_instance_id()]
	for child: Node in game.find_children("*", "AudioStreamPlayer", true, false):
		var voice := child as AudioStreamPlayer
		ids.append(voice.get_instance_id())
		if voice.stream != null:
			ids.append(voice.stream.get_instance_id())
		if voice.has_stream_playback():
			ids.append(voice.get_stream_playback().get_instance_id())
	for cue: String in sound._clips:
		ids.append(sound._clips[cue].get_instance_id())
	game.get_parent().remove_child(game)
	game.queue_free()
	await tree.process_frame
	var deadline := Time.get_ticks_msec() + 1000
	for id: int in ids:
		while is_instance_id_valid(id):
			if Time.get_ticks_msec() >= deadline:
				push_error("Shop audio survived its match: %d" % id)
				tree.quit(1)
			OS.delay_msec(8)
			await tree.process_frame


func _center(zone: String, index: int) -> Vector2:
	return _screen.node_for(zone, index).get_global_rect().get_center()


func _move(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_tree().root.push_input(motion, true)


func _button(at: Vector2, down: bool, twice := false) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.double_click = twice
	get_tree().root.push_input(event, true)


func _click(at: Vector2) -> void:
	_drag(at, at)


func _drag(from: Vector2, to: Vector2) -> void:
	_move(from)
	_button(from, true)
	_move(to)
	_button(to, false)
