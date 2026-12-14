extends RefCounted
## Ordinary Market spells. The bells and the log belong to slots, so moving,
## selling or tripling the unit under the pointer never moves the spell.

const Compost := preload("res://src/content/thorn/lib/compost_rules.gd")
const HEDGE_TOLL := &"hedge-toll"
const NURSE_LOG := &"nurse-log"
const LOG_NAME := "Nurse Log"
const DAWN_CHORUS := &"dawn-chorus"
const IDS := [HEDGE_TOLL, NURSE_LOG, DAWN_CHORUS]

const TOLL := &"core_hedge_toll"
const NURSE := &"core_nurse_log"
const LOG_MARK := &"core_nurse_log_slot"
const CHORUS_MARK := &"core_dawn_chorus"
const DEATHS := 3
const HEALTH := 2
const CARDS := [
	{
		"id": HEDGE_TOLL,
		"name": "Hedge Toll",
		"kind": "spell",
		"tier": 3,
		"cost": 5,
		"tribes": [Compost.BRIAR],
		"effects": [{"mechanic": TOLL}],
		"text": "Take a shop unit. Put both its neighbours in your Compost.",
		"reminders":
		[
			"Choose the middle of 3 units in a row. The left one goes into Compost first.",
			"Taking a marked unit this way ends its Trade Route.",
		],
	},
	{
		"id": NURSE_LOG,
		"name": LOG_NAME,
		"kind": "spell",
		"tier": 4,
		"cost": 3,
		"effects": [{"mechanic": NURSE}],
		"text":
		(
			"Next fight, the first %d deaths here each give neighbours +%d Health permanently."
			% [DEATHS, HEALTH]
		),
		"reminders":
		[
			"Mark a slot. Each new occupant can feed neighbours in both rows.",
			"Summons keep the Health for this fight only.",
		],
	},
	{
		"id": DAWN_CHORUS,
		"name": "Dawn Chorus",
		"kind": "spell",
		"tier": 4,
		"cost": 4,
		"effects": [{"mechanic": CHORUS_MARK}],
		"text": "At the start of the next fight, trigger this row’s death effects.",
		"reminders":
		[
			"Choose a unit whose death effect works without a killer. Mark one row per fight.",
			"Units act from left to right, without dying. Effects that need a killer do nothing.",
		],
	},
]


static func install(content: GameContent) -> void:
	var registry := content.registry
	registry.register(TOLL, HedgeToll.new())
	registry.register(NURSE, NurseLog.new())
	registry.register(LOG_MARK, Mechanic.new())
	registry.register(CHORUS_MARK, DawnChorus.new())
	# Leave the ordinary slot pill to Guard posts and Fallow.
	for key: StringName in [TOLL, NURSE, LOG_MARK, CHORUS_MARK]:
		content.display[String(key)] = {"hidden": true}
	var before := content.library.errors.size()
	content.library.add_cards(CARDS, registry)
	content.errors.append_array(content.library.errors.slice(before))
	for id: StringName in IDS:
		content._card_reminders[String(id)] = Array(content.library.get_card(id).reminders)


static func targets(player: PlayerState, id: StringName, geometry: BoardGeometry) -> Array[int]:
	var out: Array[int] = []
	match id:
		HEDGE_TOLL:
			var shop := player.shop_units
			for i: int in range(1, shop.size() - 1):
				if PlayerState.NO_CARD not in [shop[i - 1], shop[i], shop[i + 1]]:
					out.append(i)
		NURSE_LOG:
			for slot: int in player.slots.size():
				if LOG_MARK not in player.slots[slot].keywords:
					out.append(slot)
		DAWN_CHORUS:
			for slot: int in player.slots.size():
				if CHORUS_MARK in player.slots[slot].keywords:
					return out
			return singers(player, geometry.front + geometry.back)
	return out


## A live preview can keep asking after the cast, even with nobody left in the row.
static func singers(player: PlayerState, slots: Array[int]) -> Array[int]:
	var out: Array[int] = []
	for slot: int in slots:
		var unit := player.board[slot]
		if unit != null and DawnChorus.sings(unit.hooks()):
			out.append(unit.uid)
	return out


## Before the next shop, outside listener dispatch. Remove only our own marks.
static func begin(ctx: RecruitContext) -> void:
	for bound: BoundMechanic in ctx.player.standing:
		if bound.id == NURSE:
			ctx.player.standing.erase(bound)
			break
	for slot: int in ctx.player.slots.size():
		for key: StringName in [LOG_MARK, CHORUS_MARK]:
			if key in ctx.player.slots[slot].keywords:
				ctx.slot_clear_keyword(slot, key, null)


class HedgeToll:
	extends Mechanic

	func play_target(_params: MechanicParams) -> Target:
		return Target.SHOP_UNIT

	func on_played(
		ctx: RecruitContext, spell: Unit, _target: Unit, _params: MechanicParams
	) -> void:
		if not ctx.trigger(spell, TOLL):
			return
		var middle := ctx.take_from_shop(ctx.target_index, spell)
		var left := ctx.take_from_shop(ctx.target_index - 1, spell)
		var right := ctx.take_from_shop(ctx.target_index + 1, spell)
		ctx.heap_add(Compost.HEAP, left, spell)
		ctx.heap_add(Compost.HEAP, right, spell)
		ctx.give_card(middle, spell)


class NurseLog:
	extends Mechanic

	func play_target(_params: MechanicParams) -> Target:
		return Target.SLOT

	func on_played(
		ctx: RecruitContext, spell: Unit, _target: Unit, _params: MechanicParams
	) -> void:
		if ctx.trigger(spell, NURSE):
			ctx.slot_keyword(ctx.target_index, LOG_MARK, spell)
			ctx.add_standing(NURSE)

	# Count actual deaths before returns, even if the neighbours all died together.
	# The fight copy owns the counts. A ghost gets the same fight buffs with no write-back.
	func on_any_death(
		combat: Combat, _unit: CombatUnit, dead: CombatUnit, _params: MechanicParams
	) -> void:
		if dead.side != combat.listening_side:
			return
		var side := combat.bridge(dead.side)
		if LOG_MARK not in side.slot(dead.slot).keywords:
			return
		var key := StringName("core_nurse_log_%d" % dead.slot)
		var used := side.state_int(key)
		if used >= DEATHS or not combat.trigger_side(dead.side, NURSE):
			return
		side.set_state(key, used + 1)
		for slot: int in combat.geometry.neighbours(dead.slot):
			var ally := combat.unit_at(dead.side, slot)
			if ally != null and not ally.is_dead():
				var index := combat.events.size()
				combat.buff(ally, 0, HEALTH, dead, true)
				if combat.events.size() > index:
					combat.events[index]["source_name"] = LOG_NAME
		# A buff can query the other side's Reserve Renown. The next death
		# listener (for example Hazard Pay) still belongs to the fallen unit's side.
		combat.listening_side = dead.side


class DawnChorus:
	extends Mechanic

	func play_target(_params: MechanicParams) -> Target:
		return Target.FRIENDLY_UNIT

	func on_played(ctx: RecruitContext, spell: Unit, target: Unit, _params: MechanicParams) -> void:
		if ctx.trigger(spell, CHORUS_MARK):
			for slot: int in ctx.geometry().row_of(target.slot):
				ctx.slot_keyword(slot, CHORUS_MARK, spell)

	static func sings(hooks: Array[BoundMechanic]) -> bool:
		for hook: BoundMechanic in hooks:
			if (
				hook.mechanic.has_death_effect()
				and hook.id not in [&"destroy_killer", &"sting_killer"]
			):
				return true
		return false

	# Each occupied slot joins the ordinary opening order. Combat skips fallen
	# starters, resolves deaths between singers and doubles effects for Dirge-singer.
	func on_start_of_combat(combat: Combat, unit: CombatUnit, _params: MechanicParams) -> void:
		if sings(unit.hooks()) and combat.trigger(unit, CHORUS_MARK):
			combat.run_death_effects(unit)
