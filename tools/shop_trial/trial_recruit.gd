extends Recruit
## Desktop experiment only. No changes to the shipping rules, record hash or ghost store.

const CONTROL := "control"
const VISITORS := "visitors"
const STAMPED := "stamped"

var mode: String
var visitors: Dictionary[int, Array] = {}
var _opening := false


static func install(game: GameSession, variant: String) -> void:
	assert(variant in [CONTROL, VISITORS, STAMPED])
	assert(game.round_number == 0)
	# Never write an experimental run with the shipping game's replay recipe.
	game.record_recipe = {}
	if variant != CONTROL:
		var trial := new(game)
		trial.mode = variant
		game.recruit = trial


static func identity(variant: String) -> Dictionary:
	var build := RecordBuild.identity()
	var source := FileAccess.get_sha256("res://tools/shop_trial/trial_recruit.gd")
	build["rules_hash"] = ("%s/%s/%s" % [build["rules_hash"], source, variant]).sha256_text()
	return build


static func floor_tier(turn: int) -> int:
	return mini(6, ceili(turn / 2.0))


func start_turn(player: PlayerState, report: FightReport = null) -> void:
	_opening = mode == VISITORS
	super(player, report)
	_opening = false


func _fill_shop(player: PlayerState) -> void:
	if _opening:
		_opening = false
		var low := floor_tier(session.round_number)
		var places: Array[int] = []
		visitors[player.id] = places
		var count := session.rules.shop_units(player)
		while player.shop_units.size() < count:
			player.shop_units.append(PlayerState.NO_CARD)
		for slot: int in count:
			if player.shop_units[slot] != PlayerState.NO_CARD:
				continue
			player.shop_units[slot] = session.unit_odds.draw(
				low, maxi(low, player.tier), shop_rng(player)
			)
			places.append(slot)
			if places.size() == 2:
				break
	super(player)


func _clear_shop(player: PlayerState) -> void:
	visitors.erase(player.id)
	super(player)


func _gain(player: PlayerState, unit: Unit, target: int = -2) -> bool:
	if mode == STAMPED and unit.def.id == UnitLibrary.TRIPLE_REWARD_ID:
		var tier := session.rules.triple_reward_tier(player)
		unit.counters["trial_tier"] = tier
		# The binding belongs to this spell. Never edit the shared mechanic or definition.
		for effect: BoundMechanic in unit.mechanics:
			if effect.id == &"triple_reward":
				effect.mechanic = StampedReward.new()
	return super(player, unit, target)


class StampedReward:
	extends Mechanic

	func on_played(ctx: RecruitContext, unit: Unit, _target: Unit, _params: MechanicParams) -> void:
		if ctx.trigger(unit, &"triple_reward"):
			var tier := unit.counter(&"trial_tier")
			ctx.discover(tier, tier)
