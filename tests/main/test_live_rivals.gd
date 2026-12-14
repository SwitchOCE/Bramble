extends GutTest
## Play shares one lobby. Rivals shop after the human commits, even during a retry.

const Field := preload("res://src/table/field.gd")
const Trial := preload("res://src/table/trial_recruit.gd")
const Live := preload("res://src/table/live_rivals.gd")
const Choice := preload("res://src/table/grove_choice.gd")
const SEED := 72
const ARGS := ["--understudy", "--procession", "--trail"]

var _cards: GameContent
var _field: Field


func before_all() -> void:
	_cards = Trial.content_for(Trial.SHIFT, true)
	_field = Field.new(PackedStringArray(ARGS), true, true)
	_field.prepare(Trial.SHIFT, Field.full_seed(SEED, []))


func _fresh() -> Live:
	var flow := _field.match_game(_cards, Trial.SHIFT, SEED) as Live
	flow.require_keepsake_choice = true
	return flow


func test_play_is_ready_without_generating_or_recording_runs() -> void:
	assert_true(_field.finished())
	assert_eq(_field.problem, "")
	assert_true(_field.runs.is_empty())
	var flow := _fresh()
	var seed_value := Field.full_seed(SEED, [])
	assert_eq(flow.policies, Field.lineup(Trial.SHIFT, seed_value, PackedStringArray(ARGS)))
	assert_true(flow.session.runs.is_empty())
	flow.start_round()
	assert_null(flow.session.record)
	for seat: int in range(1, 8):
		var rival := flow.session.player(seat)
		assert_false(rival.turn_ended)
		assert_eq(rival.board_count(), 0)
		assert_false(rival.shop_units.is_empty())
	assert_false(flow.finish_round().is_empty())
	for seat: int in range(1, 8):
		var rival := flow.session.player(seat)
		assert_not_null(rival.last_fight_report)
		assert_eq(rival.last_fight_report.opponent, flow.session.opponent_of(seat))
		assert_true(rival.board_count() > 0 or rival.tier > 1, "Seat %d took a turn" % seat)

	var settled := RecordState.state_hash(flow.session)
	var fights := flow.session.fights.size()
	assert_true(flow.finish_round().is_empty())
	assert_eq(RecordState.state_hash(flow.session), settled)
	assert_eq(flow.session.fights.size(), fights)
	assert_false(flow.last_fight.is_empty())


func test_cancel_discards_live_readiness_and_recorded_controls_still_wait() -> void:
	var seed_value := Field.full_seed(SEED, [])
	var live := Field.new(PackedStringArray(ARGS), true, true)
	live.prepare(Trial.SHIFT, seed_value)
	live.cancel()
	assert_null(live.match_game(_cards, Trial.SHIFT, SEED))

	var recorded := Field.new(PackedStringArray(ARGS), true)
	recorded.prepare(Trial.SHIFT, seed_value, 0)
	assert_false(recorded.finished())
	assert_null(recorded.match_game(_cards, Trial.SHIFT, SEED))
	recorded.cancel()


func test_retry_reproduces_every_seat_and_requires_the_original_keepsake() -> void:
	var flow := _fresh()
	flow.start_round()
	assert_eq(flow.act({"type": "buy", "index": 0, "slot": 0}), "")
	for _turn: int in range(1, Choice.TURN):
		assert_false(flow.finish_round().is_empty())
		flow.start_round()

	# A refused Finish must leave every rival's shop and random streams untouched.
	var before := RecordState.state_hash(flow.session)
	assert_true(flow.finish_round().is_empty())
	assert_eq(RecordState.state_hash(flow.session), before)
	var offers := flow.keepsake_offers()
	assert_eq(offers.size(), 2)
	var pick := offers[1] if offers[0] == flow.auto_keepsake() else offers[0]
	assert_eq(flow.act({"type": "keepsake", "id": pick}), "")
	assert_false(flow.finish_round().is_empty())
	assert_eq(Choice.Keepsakes.chosen(flow.human()), pick)
	for rival: PlayerState in flow.session.alive_players():
		assert_ne(Choice.Keepsakes.chosen(rival), &"")
	flow.start_round()

	var next := Choice.TURN + 1
	var retry := _fresh()
	assert_eq(retry.repeat_before(flow.turns, next), "")
	retry.start_round()
	assert_eq(RecordState.state_hash(retry.session), RecordState.state_hash(flow.session))
	assert_eq(retry.outcomes, flow.outcomes)
	assert_true(retry.session.fights == flow.session.fights, "Every fight replays exactly")

	var missing: Array[Array] = flow.turns.duplicate(true)
	missing[Choice.TURN - 1].clear()
	var refused := _fresh()
	assert_string_contains(refused.repeat_before(missing, next), "Missing Keepsake")
	assert_eq(RecordState.state_hash(refused.session), before)


func test_the_rivals_warden_keeps_growth_from_our_fight() -> void:
	var flow := _fresh()
	flow.start_round()
	var game := flow.session
	var rival := game.player(game.opponent_of(0))
	# One Warden each so both are attacked, regardless of who swings first.
	var card := game.library.get_card(&"gate-warden")
	var warden := game.new_unit(card, false)
	rival.place(warden, 0)
	rival.gold = 0
	flow.human().place(game.new_unit(card, false), 0)
	assert_false(flow.finish_round().is_empty())
	var gained := warden.stats.perm_attack
	assert_gt(gained, 0)
	flow.start_round()
	assert_eq(rival.find_uid(warden.uid), warden)
	assert_eq(warden.stats.perm_attack, gained)
	flow.finish_round()
	assert_eq(rival.find_uid(warden.uid), warden)
	assert_gte(warden.stats.perm_attack, gained)


func test_play_out_shops_for_survivors_and_leaves_the_human_out() -> void:
	var flow := _fresh()
	flow.start_round()
	flow.human().health = 1
	flow.human().armor = 0
	flow.finish_round()
	assert_false(flow.human_alive())
	var game := flow.session
	var start := game.events.size()
	assert_false(flow.play_out_round())
	assert_eq(game.round_number, 2)
	assert_eq(flow.out_round, 1)
	assert_eq(flow.turns.size(), 1)
	# The session automatically ends idle turns. Look for actual spending.
	var spent := {}
	for event: Dictionary in game.events.slice(start):
		if event.type in ["buy", "upgrade"]:
			spent[event.player] = true
	assert_does_not_have(spent, 0)
	for seat: int in game.alive_ids():
		assert_has(spent, seat)
