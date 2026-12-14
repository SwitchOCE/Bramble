extends Mechanic
## A fallen recruit pays once, even when it returns to fight again.

const ID := &"hazard-pay"
const CAST := &"core_hazard_pay"
const MARK := &"core_hazard_mark"
const PRICE := 2
const PAYOUT := 3
const MESSAGE := "If this unit dies next fight, gain 3 gold next turn."


static func install(content: GameContent) -> void:
	if content.library.has(ID):
		return
	content.registry.register(CAST, new())
	content.registry.register(MARK, Mechanic.new())
	content.display[String(CAST)] = {"hidden": true}
	content.display[String(MARK)] = {"name": "Hazard Pay", "reminder": MESSAGE}
	content._card_reminders[String(ID)] = ["Pays once, even if the unit returns."]
	var before := content.library.errors.size()
	(
		content
		. library
		. add_cards(
			[
				{
					"id": String(ID),
					"name": "Hazard Pay",
					"kind": "spell",
					"tier": 1,
					"cost": PRICE,
					"effects": [{"mechanic": String(CAST)}],
					"text": MESSAGE,
				}
			],
			content.registry
		)
	)
	content.errors.append_array(content.library.errors.slice(before))


static func targets(player: PlayerState) -> Array[int]:
	var result: Array[int] = []
	for fighter: Unit in player.board_units():
		if not fighter.has_mechanic(MARK):
			result.append(fighter.uid)
	return result


func play_target(_params: MechanicParams) -> Target:
	return Target.FRIENDLY_UNIT


func on_played(ctx: RecruitContext, spell: Unit, target: Unit, _params: MechanicParams) -> void:
	if ctx.trigger(spell, CAST) and ctx.give_keyword(target, MARK, spell):
		# Only a buyer needs this listener. A second cast reuses the first one.
		ctx.add_standing(CAST)


func on_any_death(
	combat: Combat, _unit: CombatUnit, dead: CombatUnit, _params: MechanicParams
) -> void:
	# Death events include genuine departures from Reserve and multiple lives.
	# Triggering a death effect on a living unit never enters this hook.
	if dead.side != combat.listening_side or not dead.has_mechanic(MARK):
		return
	var side := combat.bridge(dead.side)
	if not side.writes_back or dead.fight_count(MARK) > 0:
		return
	if combat.trigger_side(dead.side, CAST):
		dead.add_fight_count(MARK)
		side.add_gold(PAYOUT, dead)


func on_start_of_turn(
	ctx: RecruitContext, _unit: Unit, _report: FightReport, _params: MechanicParams
) -> void:
	for fighter: Unit in ctx.player.all_cards() + ctx.player.waiting_pile:
		for bound: BoundMechanic in fighter.mechanics:
			if bound.id == MARK and bound.granted:
				fighter.mechanics.erase(bound)
				break
