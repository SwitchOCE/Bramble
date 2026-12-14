extends Mechanic
## A sale marks a name for one fight. The first matching fall spends the
## Ribbon, even if the killer is already dead.

const ID := &"core_black_ribbon"
const MARK := &"core_ribbon_name"
const TOTAL := &"core_keepsake_total"


static func enabled() -> bool:
	return OS.get_cmdline_user_args().has("--ribbon")


## Player counters travel with recorded opponents. Zero means no sale.
static func marked(library: UnitLibrary, index: int) -> StringName:
	if index <= 0:
		return &""
	var ids := library.ids()
	return ids[index - 1] if index <= ids.size() else &""


func on_start_of_turn(
	ctx: RecruitContext, _unit: Unit, _report: FightReport, _params: MechanicParams
) -> void:
	ctx.player.counters.erase(MARK)


func on_any_sold(ctx: RecruitContext, _unit: Unit, sold: Unit, _params: MechanicParams) -> void:
	if not sold.is_spell():
		ctx.player.counters[MARK] = ctx.session.library.ids().find(sold.def.id) + 1


func on_any_death(
	combat: Combat, _unit: CombatUnit, dead: CombatUnit, _params: MechanicParams
) -> void:
	if dead.side != combat.listening_side:
		return
	var side := combat.bridge(dead.side)
	if side.state.has(ID) or marked(combat.library, side.counter(MARK)) != dead.def.id:
		return
	side.state[ID] = dead.uid
	var killer := combat.killer_of(dead)
	if killer == null or killer.is_dead() or killer.side == dead.side:
		return
	if combat.trigger_side(dead.side, ID):
		var event: Dictionary = combat.events.back()
		event["ribbon_uid"] = dead.uid
		event["ribbon_name"] = String(dead.def.id)
		event["ribbon_victim"] = String(killer.def.id)
		combat.destroy(null, killer)
		side.add_counter(TOTAL, 1, null)
