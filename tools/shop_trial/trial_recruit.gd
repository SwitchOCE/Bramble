extends Recruit
## Desktop experiment only. No changes to the shipping rules, record hash or ghost store.

const CONTROL := "control"
const VISITORS := "visitors"
const STAMPED := "stamped"
const SHIFT := "shift"
const ShiftCards := preload("res://tools/shop_trial/shift_cards.gd")
const ShiftSpells := preload("res://tools/shop_trial/shift_spells.gd")
const ShiftRules := preload("res://tools/shop_trial/shift_rules.gd")

var mode: String
var visitors: Dictionary[int, Array] = {}
var _opening := false
var _shift: ShiftRules


static func content_for(variant: String) -> GameContent:
	var content := GameContent.load_default()
	if variant == SHIFT:
		ShiftCards.install(content)
		ShiftSpells.install(content)
	return content


static func compatible(content: GameContent, variant: String) -> bool:
	return content.errors.is_empty() and content.library.has(ShiftSpells.ID) == (variant == SHIFT)


static func economy(game: GameSession, player: PlayerState) -> Dictionary:
	var rules := game.rules as ShiftRules
	return rules.state(player) if rules != null else {}


static func install(game: GameSession, variant: String) -> void:
	assert(variant in [CONTROL, VISITORS, STAMPED, SHIFT])
	assert(game.library.has(ShiftSpells.ID) == (variant == SHIFT))
	assert(game.round_number == 0)
	# Never write an experimental run with the shipping game's replay recipe.
	game.record_recipe = {}
	if variant != CONTROL:
		var trial := new(game)
		trial.mode = variant
		if variant == SHIFT:
			trial._shift = ShiftRules.new(game.config)
			game.rules = trial._shift
		game.recruit = trial


static func identity(variant: String) -> Dictionary:
	var build := RecordBuild.identity()
	var source := FileAccess.get_sha256("res://tools/shop_trial/trial_recruit.gd")
	if variant == SHIFT:
		for script: Script in [
			ShiftCards, ShiftCards.GroveCards, ShiftSpells, ShiftSpells.WingedGlass, ShiftRules
		]:
			source += FileAccess.get_sha256(script.resource_path)
	build["rules_hash"] = ("%s/%s/%s" % [build["rules_hash"], source, variant]).sha256_text()
	return build


static func floor_tier(turn: int) -> int:
	return mini(6, ceili(turn / 2.0))


func start_turn(player: PlayerState, report: FightReport = null) -> void:
	if mode == SHIFT:
		ShiftSpells.expire(player)
		_shift.begin(player)
	_opening = mode in [VISITORS, SHIFT]
	super(player, report)
	_opening = false


func end_turn(player: PlayerState) -> void:
	if player.turn_ended:
		return
	super(player)
	if mode == SHIFT:
		_shift.finish(player)


func _fill_shop(player: PlayerState) -> void:
	if _opening and mode == SHIFT:
		_opening = false
		var before := player.shop_spells.duplicate()
		super(player)
		ShiftSpells.offer(player, before, session.round_number)
		return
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
	if mode in [STAMPED, SHIFT] and unit.def.id == UnitLibrary.TRIPLE_REWARD_ID:
		var tier := session.rules.triple_reward_tier(player)
		unit.counters["trial_tier"] = tier
		# The binding belongs to this spell. Never edit the shared mechanic or definition.
		for effect: BoundMechanic in unit.mechanics:
			if effect.id == &"triple_reward":
				effect.mechanic = StampedReward.new()
	return super(player, unit, target)


func _log(player: PlayerState, event: Dictionary) -> void:
	if mode == SHIFT and event["type"] == "buy" and event["price"] > 0:
		_shift.purchases[player.id].append(event["uid"])
	super(player, event)


func _combine(player: PlayerState, three: Array[Unit]) -> void:
	if mode != SHIFT:
		super(player, three)
		return
	var purchased := false
	for unit: Unit in three:
		ShiftSpells.remove_loan(unit)
		if unit.uid in _shift.purchases[player.id]:
			purchased = true
	var before := player.all_cards()
	super(player, three)
	# The golden gets a new UID. Only carry the purchase if one of these copies was paid for.
	if purchased:
		for unit: Unit in player.all_cards():
			if unit.golden and unit.def == three[0].def and unit not in before:
				_shift.purchases[player.id].append(unit.uid)


func targets_for(player: PlayerState, kind: Mechanic.Target, card: Unit) -> Array[int]:
	if mode == SHIFT and card.def.id == ShiftSpells.ID:
		return ShiftSpells.targets(player)
	return super(player, kind, card)


func _play_error(player: PlayerState, card: Unit, slot: int, target: int, swap: bool) -> String:
	if (
		mode == SHIFT
		and card.def.id == ShiftSpells.ID
		and target not in ShiftSpells.targets(player)
	):
		return "Choose a unit in hand without Reserve."
	return super(player, card, slot, target, swap)


class StampedReward:
	extends Mechanic

	func on_played(ctx: RecruitContext, unit: Unit, _target: Unit, _params: MechanicParams) -> void:
		if ctx.trigger(unit, &"triple_reward"):
			var tier := unit.counter(&"trial_tier")
			ctx.discover(tier, tier)
