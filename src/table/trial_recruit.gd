extends Recruit
## Table rules stay separate from the stored ghost field and its record format.

const CONTROL := "control"
const VISITORS := "visitors"
const STAMPED := "stamped"
const SHIFT := "shift"
const ShiftCards := preload("res://src/table/shift_cards.gd")
const ShiftSpells := preload("res://src/table/shift_spells.gd")
const Graft := preload("res://src/table/grove_graft.gd")
const ShiftRules := preload("res://src/table/shift_rules.gd")
const Trail := preload("res://src/table/grove_trail.gd")
const GroveChoice := preload("res://src/table/grove_choice.gd")
const Ribbon := preload("res://src/table/grove_ribbon.gd")
const Market := preload("res://src/table/market.gd")

var mode: String
var visitors: Dictionary[int, Array] = {}
var _opening := false
var _shift: ShiftRules
var _shelf: ShopOdds
var _bought_slots: Dictionary[int, Dictionary] = {}
var _buying := -1


static func content_for(variant: String, market: bool = false) -> GameContent:
	var content := GameContent.load_default()
	if variant == SHIFT:
		ShiftCards.install(content)
		ShiftSpells.install(content)
		GroveChoice.Keepsakes.install(content)
		if market:
			Market.install(content)
	return content


static func compatible(content: GameContent, variant: String, market: bool = false) -> bool:
	return (
		content.errors.is_empty()
		and (not market or variant == SHIFT)
		and content.library.has(Market.Barter.ID) == market
		and content.registry.has(Market.Barter.CAST) == market
		and content.library.has(Market.NightMail.ID) == market
		and content.registry.has(Market.NightMail.CAST) == market
		and content.registry.has(Market.LateSpells.CHORUS_MARK) == market
		and content.registry.has(Market.Leafmould.TAKE) == market
		and content.registry.has(Market.Leafmould.BURY) == market
		and content.library.has(ShiftSpells.ID) == (variant == SHIFT)
		and content.library.has(Graft.ID) == (variant == SHIFT and Graft.enabled())
		and content.registry.has(Ribbon.ID) == (variant == SHIFT and Ribbon.enabled())
	)


static func economy(game: GameSession, player: PlayerState) -> Dictionary:
	var rules := game.rules as ShiftRules
	if rules == null:
		return {}
	var savings := rules.state(player)
	if not rules is Trail and player.tier in [4, 5]:
		# The session exposes its recruit phase as the base Recruit type.
		var offer: Dictionary = game.recruit.call("partner", player)
		savings["offer_slot"] = offer.get("slot", -1)
		if not offer.is_empty():
			var options: Array[StringName] = offer["options"]
			savings["offer_price"] = rules.unit_price(player, game.library.get_card(options[0]))
	return savings


static func install(game: GameSession, variant: String, trail: bool = Trail.enabled()) -> void:
	assert(variant in [CONTROL, VISITORS, STAMPED, SHIFT])
	assert(game.library.has(ShiftSpells.ID) == (variant == SHIFT))
	assert(game.library.has(Graft.ID) == (variant == SHIFT and Graft.enabled()))
	assert(game.registry.has(Ribbon.ID) == (variant == SHIFT and Ribbon.enabled()))
	assert(game.round_number == 0)
	# Never write an experimental run with the shipping game's replay recipe.
	game.record_recipe = {}
	if variant != CONTROL:
		var trial := new(game)
		trial.mode = variant
		if variant == SHIFT:
			if game.library.has(Market.NightMail.ID):
				trial._shelf = Market.configure(game)
			trial._shift = Trail.new(game.config) if trail else ShiftRules.new(game.config)
			if trial._shelf != null:
				trial._shift.income_limit = Market.BASE_INCOME_LIMIT
			game.rules = trial._shift
		game.recruit = trial


static func identity(
	variant: String, trail: bool = Trail.enabled(), market: bool = false
) -> Dictionary:
	var build := RecordBuild.identity()
	var source := _source_hash("res://src/table/trial_recruit.gd")
	if variant == SHIFT:
		for script: Script in [
			ShiftCards,
			ShiftCards.GroveCards,
			ShiftSpells,
			ShiftSpells.WingedGlass,
			ShiftRules,
			GroveChoice,
			GroveChoice.Keepsakes,
			GroveChoice.Keepsakes.Standard
		]:
			source += _source_hash(script.resource_path)
		if market:
			source += "/market/"
			for script: Script in [
				Market,
				Market.Barter,
				Market.NightMail,
				Market.HazardPay,
				Market.FirstSpells,
				Market.LateSpells,
				Market.Leafmould
			]:
				source += _source_hash(script.resource_path)
		if Graft.enabled():
			var graft_rules: Script = Graft
			source += _source_hash(graft_rules.resource_path)
		if Ribbon.enabled():
			var ribbon_rules: Script = Ribbon
			source += _source_hash(ribbon_rules.resource_path)
		if trail:
			var trail_rules: Script = Trail
			source += _source_hash(trail_rules.resource_path)
	build["rules_hash"] = ("%s/%s/%s" % [build["rules_hash"], source, variant]).sha256_text()
	return build


## As in RecordBuild, hash the compiled script when a pack remaps a source path.
static func _source_hash(path: String) -> String:
	if FileAccess.file_exists(path + ".remap"):
		var mapping := ConfigFile.new()
		if mapping.load(path + ".remap") == OK:
			path = str(mapping.get_value("remap", "path", path))
	return FileAccess.get_sha256(path)


static func floor_tier(turn: int) -> int:
	return mini(6, ceili(turn / 2.0))


func start_turn(player: PlayerState, report: FightReport = null) -> void:
	if mode == SHIFT:
		if _shelf != null:
			var ctx := RecruitContext.new(session, self, player)
			Market.FirstSpells.begin(ctx)
			Market.LateSpells.begin(ctx)
		ShiftSpells.expire(player)
		_shift.begin(player)
		_bought_slots.erase(player.id)
	_opening = mode in [VISITORS, SHIFT]
	super(player, report)
	_opening = false


func end_turn(player: PlayerState) -> void:
	if player.turn_ended:
		return
	super(player)
	if mode == SHIFT:
		_shift.finish(player)
		if _shelf != null:
			Market.FirstSpells.finish(RecruitContext.new(session, self, player))


func _fill(shop: Array[StringName], size: int, odds: ShopOdds, player: PlayerState) -> void:
	if _shelf != null and odds == session.spell_odds:
		Market.fill_spells(shop, size, odds, player.tier, shop_rng(player))
		return
	super(shop, size, _shelf if _shelf != null and odds == session.unit_odds else odds, player)


func _fill_shop(player: PlayerState) -> void:
	if mode == SHIFT:
		var before := player.shop_spells.duplicate()
		var kept: Array[StringName] = []
		if _opening and _shift is Trail:
			kept = player.shop_units.duplicate()
		super(player)
		if _opening:
			_opening = false
			ShiftSpells.offer(player, before, session.round_number)
			if _shift is Trail:
				(_shift as Trail).open_shop(session, player, kept)
		if session.library.has(Graft.ID):
			Graft.offer(player, before)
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
	_bought_slots.erase(player.id)
	if _shift is Trail:
		(_shift as Trail).expire(player)
	super(player)


func _settle(player: PlayerState) -> void:
	super(player)
	if _shift is Trail:
		(_shift as Trail).discard_taken(player)  # Graft and Bury remove units without a buy.


func _gain(player: PlayerState, unit: Unit, target: int = -2) -> bool:
	if mode in [STAMPED, SHIFT] and unit.def.id == UnitLibrary.TRIPLE_REWARD_ID:
		var tier := session.rules.triple_reward_tier(player)
		unit.counters["trial_tier"] = tier
		# The binding belongs to this spell. Never edit the shared mechanic or definition.
		for effect: BoundMechanic in unit.mechanics:
			if effect.id == &"triple_reward":
				effect.mechanic = StampedReward.new()
	return super(player, unit, target)


## Practice records the gesture alongside the Keepsake choice. It never enters
## the core action list. No vacancy, departure, play or gain occurs.
func swap_hand(player: PlayerState, action: Dictionary) -> String:
	if _shelf == null or not player.alive or player.turn_ended or session.runs.has(player.id):
		return "You can only swap units in your shop."
	if not player.recruit_choices.is_empty() or not player.discover_options.is_empty():
		return "Finish your choice first."
	var first := _hand_index(player, action.get("uid"))
	var second := _hand_index(player, action.get("target"))
	if first < 0 or second < 0 or first == second:
		return "Choose two different units in hand."
	var unit := player.hand[first]
	var other := player.hand[second]
	player.hand[first] = other
	player.hand[second] = unit
	_log(player, {"type": "swap_hand", "uid": unit.uid, "target_uid": other.uid})
	return ""


static func _hand_index(player: PlayerState, uid: Variant) -> int:
	if uid is int or uid is float:
		for i: int in player.hand.size():
			var unit := player.hand[i]
			if unit.uid == uid and not unit.is_spell():
				return i
	return -1


func _buy(player: PlayerState, spell: bool, index: int, target: int, slot: int) -> String:
	_buying = -1 if spell else index
	var error := super(player, spell, index, target, slot)
	_buying = -1
	return error


## The last paid recruit on the board invites a different tribe to its shop slot.
## A refresh, earlier upgrade or new turn ends the link to its empty shop slot.
func partner(player: PlayerState) -> Dictionary:
	if mode != SHIFT or _shift is Trail or player.tier not in [4, 5]:
		return {}
	var holes: Dictionary = _bought_slots.get(player.id, {})
	var bought := holes.keys()
	bought.reverse()
	for uid: int in bought:
		var at: int = holes[uid]
		var unit := player.find_uid(uid)
		if unit == null or unit not in player.board or player.shop_units[at] != PlayerState.NO_CARD:
			continue
		for tribe: String in unit.def.tribes:
			var options: Array[StringName] = []
			for def: UnitDef in session.library.drawable_cards(false):
				if def.tier != player.tier + 1 or session.unit_odds.weight_of(def.id) <= 0:
					continue
				if not def.tribes.is_empty() and not def.has_tribe(tribe):
					options.append(def.id)
			if not options.is_empty():
				return {"slot": at, "options": options}
	return {}


func _upgrade(player: PlayerState) -> String:
	var match_info := partner(player)
	var error := super(player)
	if not error.is_empty() or mode != SHIFT:
		return error
	_bought_slots.erase(player.id)
	if not match_info.is_empty():
		var options: Array[StringName] = match_info["options"]
		# All eligible units at a given tier have the same weight. Keep normal shop RNG intact.
		var rng := Rng.derive(session.seed_value, "partner:%d:%d" % [player.id, player.tier])
		player.shop_units[match_info["slot"]] = options[rng.index(options.size())]
	return ""


func _log(player: PlayerState, event: Dictionary) -> void:
	if mode == SHIFT and event["type"] == "buy" and event["price"] > 0:
		_shift.purchases[player.id].append(event["uid"])
		if _shift is Trail:
			(_shift as Trail).on_purchase(player, _buying, StringName(str(event["id"])))
		elif _buying >= 0 and player.tier in [4, 5]:
			if not _bought_slots.has(player.id):
				_bought_slots[player.id] = {}
			_bought_slots[player.id][event["uid"]] = _buying
	super(player, event)


func _combine(player: PlayerState, three: Array[Unit]) -> void:
	if mode != SHIFT:
		super(player, three)
		return
	var purchased := false
	var holes: Dictionary = _bought_slots.get(player.id, {})
	var latest := -1
	for unit: Unit in three:
		ShiftSpells.remove_loan(unit)
		if unit.uid in _shift.purchases[player.id]:
			purchased = true
		if holes.has(unit.uid):
			latest = maxi(latest, unit.uid)
	var before := player.all_cards()
	super(player, three)
	# The golden gets a new UID. Only carry the purchase if one of these copies was paid for.
	if purchased:
		for unit: Unit in player.all_cards():
			if unit.golden and unit.def == three[0].def and unit not in before:
				_shift.purchases[player.id].append(unit.uid)
				if latest >= 0:
					holes[unit.uid] = holes[latest]


func targets_for(player: PlayerState, kind: Mechanic.Target, card: Unit) -> Array[int]:
	if _shelf != null:
		if card.def.id == Market.Barter.ID:
			return Market.Barter.targets(session, player)
		if card.def.id in Market.LateSpells.IDS:
			return Market.LateSpells.targets(player, card.def.id, session.geometry)
		if card.def.id in Market.FirstSpells.IDS:
			return Market.FirstSpells.targets(player, card.def.id)
		if card.def.id == Market.HazardPay.ID:
			return Market.HazardPay.targets(player)
	if mode == SHIFT and card.def.id in [ShiftSpells.ID, Graft.ID]:
		return (
			ShiftSpells.targets(player) if card.def.id == ShiftSpells.ID else Graft.targets(player)
		)
	return super(player, kind, card)


func _play_error(player: PlayerState, card: Unit, slot: int, target: int, swap: bool) -> String:
	if mode == SHIFT and card.def.id == Graft.ID:
		var pair := Graft.targets(player)
		if pair.is_empty():
			return "Graft needs 2 units in the shop."
		if target not in pair:
			return "Choose 1 of the 2 leftmost shop units."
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
