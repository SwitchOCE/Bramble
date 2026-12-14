extends GameController

const Trial := preload("res://src/table/trial_recruit.gd")
const Guidance := preload("res://src/table/recruit_guidance.gd")
const ScenarioGuide := preload("res://src/table/scenario_guide.gd")
const Steps := preload("res://src/table/guide_steps.gd")
const Flight := preload("res://src/table/flight.gd")
const GuardPosts := preload("res://src/table/guard_posts.gd")
const ShiftSpells := preload("res://src/table/shift_spells.gd")
const Clarity := preload("res://src/table/shift_clarity.gd")
const Level := preload("res://src/table/shift_play_level.gd")
const ShiftMotion := preload("res://src/table/shift_motion.gd")
const GroveLinks := preload("res://src/table/grove_links.gd")
const Meal := preload("res://src/table/grove_meal.gd")
const GraftView := preload("res://src/table/grove_graft_view.gd")
const Discover := preload("res://src/table/grove_discover.gd")
const KeepsakeUI := preload("res://src/table/grove_keepsake_ui.gd")
const Rival := preload("res://src/table/grove_rival.gd")
const Glimpse := preload("res://src/table/grove_glimpse.gd")
const Scout := preload("res://src/table/grove_signal.gd")
const Rewatch := preload("res://src/table/grove_rewatch.gd")
const Welcome := preload("res://src/table/grove_welcome.gd")
const LateSpellGlass := preload("res://src/table/late_spell_glass.gd")
const ShopCast := preload("res://src/table/grove_shop_cast.gd")
const Delivery := preload("res://src/table/delivery.gd")
const Purse := preload("res://src/table/market_purse.gd")
const ShopSound := preload("res://src/table/grove_shop_sound.gd")
const HandSwap := preload("res://src/table/hand_swap.gd")
const RoomTone := preload("res://src/table/grove_room_tone.gd")
const Toolbar := preload("res://src/table/grove_result_framing.gd")
const FightTable := preload("res://src/table/grove_fight_table.gd")

var quiet := false
var guidance := true
var opening := 1
var rematch := false
var _guide: Guidance
var _scenario: ScenarioGuide
var _flight: Flight
var _shift_motion: ShiftMotion
var _links: GroveLinks
var _meal: Meal
var _keepsakes: KeepsakeUI
var _rival: Rival
var _glimpse: Glimpse
var _rewatch: Rewatch
var _welcome: Welcome
var _shop_sound: ShopSound
var _posts: Array[GuardPosts] = []
var _marks: Dictionary
var _active := false


func start(matched: GameFlow) -> void:
	var practice := matched as KeepsakeUI.Practice
	if practice != null:
		practice.require_keepsake_choice = true
	super.start(matched)
	var trial := matched.session.recruit as Trial
	if trial != null and trial.mode == Trial.SHIFT:
		if practice != null:
			FightTable.new().install(fight)
			_shop_sound = ShopSound.new()
			add_child(_shop_sound)
			if RoomTone.enabled():
				add_child(RoomTone.new(self))
			var input: ShopCast = HandSwap.new(self) if trial._shelf != null else ShopCast.new(self)
			input.cast_requested.connect(_cast_from_shop)
			recruit._input = input
			input.reset()
		else:
			ShiftSpells.attach(recruit)
		Clarity.install(self)
		recruit._stage.add_child(Level.new(recruit))
		recruit._tips.content = matched.content
		fight._tips.content = matched.content
		_shift_motion = ShiftMotion.new()
		add_child(_shift_motion)
		_shift_motion.setup(self)
	for screen: GlassScreen in [recruit, fight]:
		var posts := GuardPosts.new(screen)
		screen._stage.add_child(posts)
		_posts.append(posts)
	_guide = Guidance.new(self)
	recruit._stage.add_child(_guide)
	if trial != null and trial.mode == Trial.SHIFT:
		_links = GroveLinks.new(self, _guide)
		recruit._stage.add_child(_links)
		_meal = Meal.new(self)
		recruit._stage.add_child(_meal)
		if matched.content.library.has(Trial.Graft.ID):
			recruit._stage.add_child(GraftView.new(self))
		if matched.content.library.has(Trial.Market.LateSpells.NURSE_LOG):
			recruit._stage.add_child(LateSpellGlass.new(self))
		if practice != null and opening == 1:
			Discover.install(recruit, matched)
			if matched.content.library.has(Trial.Market.NightMail.ID):
				recruit._stage.add_child(Delivery.new(self))
				recruit._stage.add_child(Purse.new(self))
			_rival = Rival.new(self)
			recruit._stage.add_child(_rival)
			_glimpse = Glimpse.new(self)
			recruit._stage.add_child(_glimpse)
			if matched.session.round_number == 1:
				_welcome = Welcome.new(self)
				recruit._stage.add_child(_welcome)
		if practice != null and practice.keepsakes_enabled:
			_keepsakes = KeepsakeUI.new(self)
			recruit._stage.add_child(_keepsakes)
			_keepsakes.refresh()
	if opening > 1 and flow.session.round_number == opening:
		_scenario = ScenarioGuide.new(recruit, _guide, opening)
		recruit._stage.add_child(_scenario)
		# A card travelling across the table always passes above the guide.
		recruit._stage.move_child(_scenario, recruit._cards.get_index())
	_flight = Flight.new()
	add_child(_flight)
	_flight.setup(self)
	_update_guidance()


## Buying a spell appends it to the hand. Use that exact copy, even with a twin
## already held. Only the play redraws the table and sounds the accepted gesture.
func _cast_from_shop(index: int, target: int) -> void:
	if phase != Phase.RECRUIT:
		return
	var hand := flow.human().hand.size()
	var reason := flow.act({"type": "buy", "spell": true, "index": index})
	if not reason.is_empty():
		_show_recruit(reason)
		return
	recruit.ask({"type": "play", "hand": hand, "slot": -1, "target": target})


## Practice records only accepted inputs, including Keepsakes, which emit no core event.
func request(action: Dictionary) -> void:
	if (
		_shop_sound == null
		or autoplay
		or phase != Phase.RECRUIT
		or action.get("type") == "end_turn"
	):
		super(action)
		return
	var turn: Array = (flow as KeepsakeUI.Practice).turns.back()
	var before := turn.size()
	var first := flow.session.events.size()
	super(action)
	if turn.size() > before:
		_shop_sound.accepted(action, flow.session.events.slice(first))


func _update_guidance() -> void:
	_flight.enabled = guidance
	if _shift_motion != null:
		_shift_motion.enabled = guidance
	_guide.set_enabled(guidance)
	if _links != null:
		_links.set_enabled(guidance)
		_meal.set_enabled(guidance)
	if _keepsakes != null:
		_keepsakes.guidance = guidance
	if _rival != null:
		_rival.guidance = guidance
		_glimpse.guidance = guidance
	if _welcome != null:
		_welcome.guidance = guidance
	for posts: GuardPosts in _posts:
		posts.set_enabled(guidance)
	_refresh_scenario()


func _refresh_scenario() -> void:
	if _scenario == null or phase != Phase.RECRUIT:
		return
	if flow.session.round_number != opening:
		_scenario.refresh({})
		_scenario.queue_free()
		_scenario = null
		return
	_scenario.refresh(Steps.current(flow, opening, rematch, guidance))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), GlassScreen.SURROUND)


## Both the history clock and the rematch link use the same completed fights.
func _show_past_board(index: int) -> void:
	var practice := flow as KeepsakeUI.Practice
	if practice == null:
		super(index)
		return
	if _past_controls == null:
		Rewatch.fit(_past_screen, flow.content)
	else:
		remove_child(_past_controls)
		_past_controls.queue_free()
	var board := _past_boards[index]
	var turn := CoreUtil.to_int(board["turn"])
	_past_screen.show_state(board)
	_past_screen.settle()
	if _rival != null:
		_rival.mark_review(_past_screen, turn)
	_past_controls = GlassUi.stage(self)
	_past_controls.z_index = 8
	var heading := "Starting boards   ·   %s" % practice.outcomes[turn]
	GlassUi.title(_past_controls, heading, 960, 8, 26)
	var framed := flow.content.library.has(ShiftSpells.ID)
	var button: Callable = Toolbar.action if framed else GlassUi.button
	if index > 0:
		button.call(
			_past_controls, "Previous", Vector2(386, 997), 206, _show_past_board.bind(index - 1)
		)
	if index + 1 < _past_boards.size():
		button.call(
			_past_controls, "Next", Vector2(608, 997), 206, _show_past_board.bind(index + 1)
		)
	var record := _recording(turn)
	if not record.is_empty():
		var press := _watch_past.bind(record)
		if framed:
			Toolbar.action(_past_controls, "Watch fight", Vector2(978, 997), 248, press, true)
		else:
			var watch := GlassUi.button(
				_past_controls, "Watch fight", Vector2(978, 997), 248, press
			)
			GlassParts.add_lit(watch, GlassParts.round_poly(watch.box_size))
	button.call(_past_controls, "Back to shop", Vector2(1242, 997), 292, _close_past_boards)


## A retry rebuilt this session up to the shop. Never consult the field or a previous run.
func _recording(turn: int) -> Dictionary:
	if turn >= flow.session.round_number:
		return {}
	for played: Dictionary in flow.session.fights:
		if played["round"] == turn and GameFlow.HUMAN in played["players"]:
			return {
				"events": played["events"],
				"damage": played["damage"],
				"loss": flow._loss_parts(played)
			}
	return {}


func _watch_past(record: Dictionary) -> void:
	_past_screen.hide()
	_past_screen.process_mode = Node.PROCESS_MODE_DISABLED
	_past_controls.hide()
	_rewatch = Rewatch.new()
	add_child(_rewatch)
	_rewatch.back_requested.connect(_back_to_boards)
	_rewatch.back_to_shop = _back_to_shop
	_rewatch.watch(_past_screen.state, record, flow.content, true)


func _back_to_boards() -> void:
	remove_child(_rewatch)
	_rewatch.queue_free()
	_rewatch = null
	_past_screen.process_mode = Node.PROCESS_MODE_INHERIT
	_past_screen.show()
	_past_controls.show()


func _back_to_shop() -> void:
	_back_to_boards()
	_close_past_boards()


func _input(event: InputEvent) -> void:
	if phase != Phase.PAST_BOARDS:
		super(event)
		return
	# The shop is asleep, including its debug autoplay toggle.
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != KEY_ESCAPE:
		return
	get_viewport().set_input_as_handled()
	if _rewatch != null:
		_back_to_boards()
	else:
		_close_past_boards()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_ESCAPE and phase == Phase.RECRUIT:
		var input := recruit._input as HandSwap
		if input != null and input.cancel_drag():
			get_viewport().set_input_as_handled()
		return
	if key.keycode != KEY_H:
		return
	if phase not in [Phase.RECRUIT, Phase.FIGHT] or not can_process():
		return
	if recruit._compost != null or recruit._auras != null or fight._compost != null:
		return
	guidance = not guidance
	_update_guidance()
	get_viewport().set_input_as_handled()


func _show_recruit(message: String, events: Array = []) -> void:
	# Keep the last fight's gold notice until the player can see the shop.
	if _keepsakes != null and message.is_empty():
		message = _keepsakes.opening_notice
	var state := ViewAdapter.recruit_state(flow, message, events)
	_marks = RecruitDuplicates.marks(state)
	var trial := flow.session.recruit as Trial
	if trial == null:
		recruit.show_state(state)
		_refresh_scenario()
		return
	var display: Dictionary = state["display"]
	if display.has("mouse_hand_me_down"):
		display["mouse_hand_me_down"]["reminder"] = (
			"On death, this gives its Attack to the nearest friendly Mouse for this fight. "
			+ "Renown and borrowed Attack stay behind."
		)
	if trial.mode in [Trial.STAMPED, Trial.SHIFT]:
		for zone: String in ["hand", "waiting_pile"]:
			var cards: Array = state[zone]
			var units := flow.human().hand if zone == "hand" else flow.human().waiting_pile
			for i: int in units.size():
				var tier := units[i].counter(&"trial_tier")
				if tier > 0:
					cards[i]["text"] = "Discover a tier %d unit." % tier
					if zone == "hand" and trial._shelf != null and flow is KeepsakeUI.Practice:
						cards[i]["text"] = "Drag onto the board to Discover a tier %d unit." % tier
					cards[i]["name"] = "Tier %d reward" % tier
					cards[i]["trial_tier"] = tier
	else:
		var offers: Array = state["shop_units"]
		for i: int in trial.visitors.get(0, []):
			if offers[i] != null:
				var tips: Array = offers[i]["reminders"]
				tips.append("Visitor: Refresh replaces this with a regular offer.")
	if trial.mode == Trial.SHIFT:
		if flow is KeepsakeUI.Practice:
			state["hand_swaps"] = trial._shelf != null
			for offer: Variant in state.shop_spells:
				var card := CoreUtil.to_dict(offer)
				var destination := ShopCast.destination(card)
				if not destination.is_empty():
					var hints: Array = card.reminders
					hints.append(
						"Drag onto %s to cast now or into your hand to save." % destination
					)
		var savings := Trial.economy(flow.session, flow.human())
		state["shift_savings"] = savings
		state["tier_up_drop"] = savings["pending"]
		Clarity.prepare(state, flow)
	recruit.show_state(state)
	if trial.mode == Trial.SHIFT:
		Clarity.refresh(recruit)
		if _keepsakes != null:
			_keepsakes.refresh()
		if _welcome != null and flow.session.round_number > 1:
			Scout.offer(_glimpse, _rival)
			_welcome.queue_free()
			_welcome = null
	_refresh_scenario()
	for zone: String in ["shop", "hand"]:
		var cards: Array = state["shop_units" if zone == "shop" else "hand"]
		for i: int in cards.size():
			var node := recruit.node_for(zone, i)
			if node == null:
				continue
			var old := node.get_node_or_null("TrialMark")
			if old != null:
				node.remove_child(old)
				old.queue_free()
			var data := CoreUtil.to_dict(cards[i])
			if data.has("trial_tier"):
				_mark(node, "Tier %d" % data["trial_tier"], -19)
			elif zone == "shop" and i in trial.visitors.get(0, []):
				_mark(node, "Visitor", -42)


func _mark(card: Control, words: String, top: float) -> void:
	var center := card.size.x / 2.0
	var mark := GlassUi.title(card, words, center, top, 22, Color("b9f2dd"))
	mark.name = "TrialMark"
	mark.stroke_width = 5
	mark.stroke_colour = Color("132925")
	mark.refresh()


## A glance finds the third copies. Point to one and its matching pair comes into the light.
## Only the art changes. Stats, lead, hover text and all hit targets stay as they were.
func _process(delta: float) -> void:
	if autoplay and phase == Phase.RECRUIT and _keepsakes != null and _keepsakes.autoplay_pick():
		return
	super(delta)
	if phase != Phase.RECRUIT or (not quiet and not _active):
		return
	var focus := ""
	for target: Dictionary in recruit._targets:
		var node: Control = target.get("node")
		var card := node as GlassCard
		if is_instance_valid(card) and (card._hot or card.is_held()):
			focus = str(target["card"]["id"])
			break
	_active = false
	for target: Dictionary in recruit._targets:
		var zone: String = target["kind"]
		var node: Control = target.get("node")
		var card := node as GlassCard
		if not is_instance_valid(card) or not _marks.has(zone):
			continue
		var idx: int = target["index"]
		var mark: int = _marks[zone][idx]
		var strength := 1.0
		if not quiet or card._hot or card.is_held():
			strength = 0.0
		elif focus != "":
			if target["card"]["id"] == focus and not card.golden:
				strength = 0.0
		elif mark == RecruitDuplicates.Mark.TRIPLE:
			strength = 0.0
		elif mark == RecruitDuplicates.Mark.OWNED_EDGE or card.golden:
			strength = 0.48
		var material_face := card._face.material as ShaderMaterial
		var level: Variant = material_face.get_shader_parameter("quiet_glass")
		var current: float = level if level != null else 0.0
		if current != strength:
			material_face.set_shader_parameter(
				"quiet_glass", move_toward(current, strength, delta * 8.0)
			)
			_active = true
