extends Mechanic
## Last Standard. One mark per side, even if its slot stays empty all fight.

const ID := &"core_last_standard"
var _total: StringName


class Mark:
	var donor: CombatUnit
	var attack: int
	var total: StringName


## Keep the original layers for gifts and copies. Only displayed and striking Attack
## change. Later buffs add to both values and the normal return rules drop the loan.
class Borrowed:
	extends StatBlock
	var _replacement: int

	func _init(original: StatBlock, amount: int) -> void:
		for layer: String in FightSnapshot.LAYERS:
			set(layer, original.get(layer))
		stat_max = original.stat_max
		_replacement = amount - combat_attack

	func attack() -> int:
		return clampi(_replacement + combat_attack + aura_attack + renown, 0, stat_max)


func _init(total: StringName) -> void:
	_total = total


func on_any_death(
	combat: Combat, _unit: CombatUnit, dead: CombatUnit, _params: MechanicParams
) -> void:
	if dead.side != combat.listening_side:
		return
	var side := combat.bridge(dead.side)
	if side.state.has(ID):
		return
	var mark := Mark.new()
	mark.donor = dead
	mark.attack = dead.stats.own_attack()
	mark.total = _total
	side.state[ID] = mark
	# A return has a new combat UID. Fight counts follow the original even for a token.
	dead.add_fight_count(ID)
	# Deaths in one batch are logged together before any death hooks. Let playback
	# light exactly the right death, even if a different arrival never claims the slot.
	for i: int in range(combat.events.size() - 1, -1, -1):
		var event := combat.events[i]
		if event.type == "death" and event.uid == dead.uid:
			event["standard_attack"] = mark.attack
			break


func on_fight_enter(
	combat: Combat, _unit: CombatUnit, entered: CombatUnit, _params: MechanicParams
) -> void:
	if entered.side == combat.listening_side:
		offer(combat, entered)


func after_friendly_return(
	combat: Combat, _unit: CombatUnit, back: CombatUnit, _params: MechanicParams
) -> void:
	offer(combat, back)


## Air Marshal and War-drummer also call this before starting a nested action.
static func offer(combat: Combat, entered: CombatUnit) -> void:
	var side := combat.bridge(entered.side)
	var mark: Mark = side.state.get(ID)
	if mark == null or entered.slot != mark.donor.slot or entered.fight_count(ID) > 0:
		return
	if entered.is_dead() or not combat.trigger_side(entered.side, ID):
		return
	side.state[ID] = null
	var previous := entered.attack()
	entered.stats = Borrowed.new(entered.stats, mark.attack)
	# A replacement is a stats update. A buff would show an additive +N in replay.
	var event := entered.view(combat.geometry)
	event["type"] = "stats"
	event["mechanic"] = String(ID)
	event["standard_attack"] = mark.attack
	event["own_attack"] = entered.stats.own_attack()
	event["previous_attack"] = previous
	event["permanent"] = false
	event["aura_attack"] = entered.stats.aura_attack
	event["aura_health"] = entered.stats.aura_health
	event["after"] = combat.events.size() - 1
	combat.log_side(side, event, mark.donor)
	# Also refresh auras that read the unit's current Attack.
	side.add_counter(mark.total, 1, null)
