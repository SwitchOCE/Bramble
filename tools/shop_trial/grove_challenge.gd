extends "res://tools/shop_trial/scenario_guide.gd"
## Play six ordinary Forage turns, then leave every move legal.

const Field := preload("res://tools/shop_trial/field.gd")
const Game := preload("res://tools/shop_trial/trial_controller.gd")
const Practice := preload("res://tools/shop_trial/practice_flow.gd")
const Steps := preload("res://tools/shop_trial/grove_challenge_steps.gd")
const Flank := preload("res://tools/shop_trial/grove_flank.gd")
const Apple := preload("res://tools/shop_trial/grove_apple.gd")
const SEED := 103
const TURN := 7

var _game: Game
var _scouted := false
var _coaching := false
var _report: Dictionary
var _more: GlassBox
var _less: GlassBox
var _flank := Flank.new()


## The prepared shops depend on both the field and the policies in its seats.
static func offered_seed(args: PackedStringArray) -> int:
	if "--graft" in args or "--ribbon" in args:
		return 0
	if "--understudy" in args and "--procession" in args:
		if "--trail" in args:
			return Apple.SEED if Field.full_seed(Apple.SEED, args) == 2536 else 0
		return Flank.SEED if Field.full_seed(Flank.SEED, args) == 2464 else 0
	if "--understudy" in args or "--procession" in args or "--trail" in args:
		return 0
	return SEED if Field.full_seed(SEED, args) == 1824 else 0


## Keep all six starting formations for the history clock and Results.
static func prepare(flow: Practice, boards: Array[Dictionary]) -> String:
	var bot := SimpleBot.new(Rng.derive(flow.game_seed, "autoplay"))
	var catalog := {}
	for turn: int in range(1, TURN):
		flow.start_round()
		if not flow.keepsake_offers().is_empty():
			var choice := flow.act({"type": "keepsake", "id": String(flow.auto_keepsake())})
			if not choice.is_empty():
				return choice
		for step: int in Bot.MAX_ACTIONS:
			if flow.human().turn_ended:
				break
			var problem := flow.act(bot.choose(flow.session, flow.human()))
			if not problem.is_empty():
				return problem
		if not flow.human().turn_ended:
			return "Opening stalled on turn %d." % turn
		var fight := flow.finish_round()
		if fight.is_empty() or not flow.human_alive() or flow.is_over():
			return "The practice game ended before turn 7."
		var events: Array = fight["events"]
		ViewAdapter.add_fight_cards(flow.content, [events[0]], catalog)
		var opening := FightReplay.start(ViewAdapter.fight_base(flow, fight), catalog)
		opening.apply(CoreUtil.to_dict(events[0]))
		boards.append(opening.steps[0]["state"])
	return ""


static func _last_turn(game: Game) -> int:
	return TURN + 1 if game.flow.game_seed == Apple.SEED else TURN


static func can_replay(game: Game) -> bool:
	var flow := game.flow as Practice
	var last := _last_turn(game)
	return (
		(flow.session.round_number >= TURN and flow.session.round_number <= last)
		or (
			flow.session.round_number == last + 1
			and game.phase in [Game.Phase.RECRUIT, Game.Phase.PAST_BOARDS]
			and flow.turns[last].is_empty()
		)
	)


static func install(game: Game) -> void:
	var table := game.recruit
	table.settle()
	var guide := new(game)
	table._stage.add_child(guide)
	table._stage.move_child(guide, table._cards.get_index())


func _init(game: Game) -> void:
	super(game.recruit, game._guide, TURN, _last_turn(game))
	_game = game
	process_priority = 2
	var edge := _screen.slot_xy(3).x + _screen.card_box().x
	position.x = roundf((edge + L1Layout.middle().end.x - WIDTH) * 0.5)
	_more = GlassUi.button(self, "Show hint", Vector2.ZERO, 190, _help.bind(true))
	_less = GlassUi.button(self, "Hide hint", Vector2.ZERO, 190, _help.bind(false))
	for box: GlassBox in [_more, _less]:
		box.scale = Vector2.ONE * 0.70
	hide()


func _help(show_hint: bool) -> void:
	_coaching = show_hint


func _layout() -> void:
	super()
	# The scout and the player list use the left. This guide sits on the right.
	_hints.reserve_left = false
	for box: GlassBox in [_more, _less]:
		var span := box.size * box.scale
		box.position = (
			Vector2(WIDTH - PAD - span.x, _foot.position.y + (_foot.size.y - span.y) * 0.5).round()
		)
		box.visible = _expanded and _step.get("interactive", true) and _coaching == (box == _less)
		if box.visible:
			size.y = maxf(size.y, box.position.y + span.y + PAD)


func _process(_delta: float) -> void:
	if not can_replay(_game):
		queue_free()
		return
	if _game.phase != Game.Phase.RECRUIT or not _game.guidance:
		hide()
		return
	var flow := _game.flow as Practice
	if flow.session.round_number == TURN:
		_scouted = _scouted or _game._glimpse.visible
		match flow.game_seed:
			Apple.SEED:
				refresh(Apple.current(flow, _coaching))
			Flank.SEED:
				refresh(_flank.current(flow, _coaching))
			_:
				refresh(Steps.current(flow, _scouted, _coaching))
	elif flow.game_seed == Apple.SEED:
		var last := flow.session.round_number - 1
		if _report.get("turn", 0) != last:
			_coaching = false
			_report = Apple.report(flow, last)
		refresh(Apple.follow_up(flow, _report, _coaching))
	else:
		if _report.is_empty():
			_coaching = false
			match flow.game_seed:
				Flank.SEED:
					_report = Flank.report(flow, TURN)
				_:
					_report = Steps.report(flow, TURN)
		refresh(
			Steps.page(
				str(_report.outcome),
				str(_report.seen),
				str(_report.tip if _coaching else _report.next)
			)
		)
	_hints.reserve_left = false
	var badge := _game._keepsakes._tip
	var order := _screen._stage.get_node_or_null("AttackOrder") as Control
	if (
		not _screen._hover_allowed()
		or _screen._tips.tip.visible
		or _screen._tips._previewing
		or _screen._triple.active()
		or (is_instance_valid(badge) and badge.visible)
		or (order != null and order.visible)
		or _game._links.visible
	):
		hide()
