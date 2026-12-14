extends RefCounted
## Trial-only standing rules. The choice and earned totals travel with the player.
## FightSide owns the per-fight limits, including on a read-only opponent.

const Locust := preload("res://src/content/locust/lib/locust.gd")
const Ribbon := preload("res://tools/shop_trial/grove_ribbon.gd")
const Standard := preload("res://tools/shop_trial/grove_standard.gd")
const HORN := &"core_swarm_horn"
const SHELL := &"core_spare_shell"
const CREST := &"core_family_crest"
const STANDARD := Standard.ID
const RIBBON := Ribbon.ID
# These four are always in the bag. Only a Ribbon game registers the fifth.
const IDS: Array[StringName] = [HORN, SHELL, CREST, STANDARD]
const TOTAL := &"core_keepsake_total"
const GIFTS := &"core_crest_gifts"
const CARDS := {
	RIBBON:
	{
		"name": "Black Ribbon",
		"text":
		(
			"Each turn, your last unit sale marks its twins. "
			+ "The first marked ally to fall takes its killer with it."
		),
		"detail": "Golden copies count. A trade spends the Ribbon for that fight.",
		"art": "bitter-toad",
	},
	HORN:
	{
		"name": "Swarm Horn",
		"text":
		(
			"The first time a front-row Guard is attacked each fight, "
			+ "summon a Hopper in each empty slot behind it."
		),
		"detail": "Hoppers start as 2/2 Locusts. A Guard in the middle can call 2 at once.",
		"art": "hedge-knight",
	},
	SHELL:
	{
		"name": "Spare Shell",
		"text": "Each fight, the first unit to step in from your hand gains an extra Molt.",
		"detail":
		(
			"Keep a unit with Reserve in hand. Molt returns it with 1 Health, "
			+ "then gives it +2/+2 permanently."
		),
		"art": "husk-sentry",
	},
	CREST:
	{
		"name": "Family Crest",
		"text": "Twice per fight, a Mouse that inherits Attack gives its slot 2 Renown.",
		"detail": "From the next fight, starters and reservists there get +1/+1 per Renown.",
		"art": "hedgerow-scout",
	},
	STANDARD:
	{
		"name": "Last Standard",
		"text":
		(
			"Each fight, your first fallen ally marks its slot. "
			+ "The next different unit there borrows its Attack."
		),
		"detail": "This replaces its own Attack until it falls. Renown and auras still apply.",
		"art": "toothpick-ballista",
	},
}


static func info(id: StringName) -> Dictionary:
	var card: Dictionary = CARDS.get(id, {})
	return card.duplicate()


static func chosen(player: PlayerState) -> StringName:
	for id: StringName in IDS:
		if player.has_standing(id):
			return id
	return RIBBON if player.has_standing(RIBBON) else &""


static func progress(player: PlayerState) -> String:
	var total := player.counter(TOTAL)
	match chosen(player):
		RIBBON:
			return "%d avenged" % total
		HORN:
			return "1 Hopper called" if total == 1 else "%d Hoppers called" % total
		SHELL:
			return "1 Molt granted" if total == 1 else "%d Molts granted" % total
		CREST:
			return "+%d Renown" % total
		STANDARD:
			return "1 unit borrowed Attack" if total == 1 else "%d units borrowed Attack" % total
	return ""


static func grant(game: GameSession, player: PlayerState, id: StringName) -> bool:
	if game == null or player == null:
		return false
	if (id not in IDS and id != RIBBON) or not game.registry.has(id) or chosen(player) != &"":
		return false
	if player not in game.players or game.runs.has(player.id):
		return false
	player.standing.append(game.registry.bind(MechanicSpec.new(id), false, false))
	return true


static func install(content: GameContent) -> void:
	var registry := content.registry
	if Ribbon.enabled():
		registry.register(RIBBON, Ribbon.new())
		content.display[String(Ribbon.MARK)] = {"hidden": true}
	registry.register(HORN, Horn.new())
	registry.register(SHELL, Shell.new())
	registry.register(CREST, Mechanic.new())
	registry.register(STANDARD, Standard.new(TOTAL))
	# Listen to the actual gift recipients in this library. Keep the original
	# id so printed, granted and ghost mechanics bind alike.
	registry.get_mechanic(&"mouse_hand_me_down").set_script(Gift)
	# Both can start another attack before the off-board arrival listener runs.
	registry.get_mechanic(&"pigeon_air_marshal").set_script(Marshal)
	registry.get_mechanic(&"locust_shift_drum").set_script(Drum)
	content.display[String(HORN)] = {"hidden": true}
	content.display[String(TOTAL)] = {"hidden": true}


class Uses:
	static func ready(side: FightSide, id: StringName, limit: int) -> bool:
		return (
			side.player != null
			and side.player.has_standing(id)
			and CoreUtil.to_int(side.state.get(id, 0)) < limit
		)

	static func spend(combat: Combat, side: FightSide, id: StringName, amount: int) -> bool:
		if not combat.trigger_side(side.index, id):
			return false
		side.state[id] = CoreUtil.to_int(side.state.get(id, 0)) + 1
		side.add_counter(TOTAL, amount, null)
		return true


class Horn:
	extends Mechanic

	func has_aura() -> bool:
		return true

	func aura_keywords(
		view: AuraContext, source_slot: int, target_slot: int, _params: MechanicParams
	) -> Array[StringName]:
		if view.in_combat and source_slot < 0 and view.geometry.is_front(target_slot):
			return [HORN]
		return []

	func on_attacked(
		combat: Combat, unit: CombatUnit, _attacker: CombatUnit, _params: MechanicParams
	) -> void:
		var side := combat.bridge(unit.side)
		if side.state.has(HORN) or unit.query(Q_TAUNT, 0) == 0:
			return
		# The first attack uses the opportunity even if every slot is full.
		# Empty posts, back-row Guards and attacks by the Guard never reach here.
		side.state[HORN] = true
		var open: Array[int] = []
		for slot: int in combat.geometry.behind(unit.slot):
			if combat.unit_at(unit.side, slot) == null:
				open.append(slot)
		if open.is_empty() or not combat.trigger_side(unit.side, HORN):
			return
		# Fill the named spaces first. Mother's extra Hoppers use the ordinary
		# summon order and only those that don't fit turn into Tide.
		var landed := 0
		for i: int in Locust.hopper_count(combat, unit.side, open.size()):
			if combat.halted():
				break
			var exact := i < open.size()
			var source_slot := open[i] if exact else unit.slot
			if combat.summon(unit.side, Locust.HOPPER, source_slot, exact, unit) != null:
				landed += 1
			else:
				side.add_counter(Locust.TIDE, 1, unit)
		if landed > 0:
			side.add_counter(TOTAL, landed, unit)


class Shell:
	extends Mechanic

	func on_fight_enter(
		combat: Combat, _unit: CombatUnit, entered: CombatUnit, _params: MechanicParams
	) -> void:
		if entered.side == combat.listening_side:
			offer(combat, entered)

	static func offer(combat: Combat, entered: CombatUnit) -> void:
		if not entered.from_hand or entered.is_dead():
			return
		var side := combat.bridge(entered.side)
		if not Uses.ready(side, SHELL, 1) or not Uses.spend(combat, side, SHELL, 1):
			return
		entered.add_fight_count(Locust.MOLT_EXTRA)
		if not entered.has_mechanic(Locust.MOLT):
			side.give_keyword(entered, Locust.MOLT, false)
		combat.show_uses(entered, Locust.MOLT, Locust.molt_left(entered))


class Marshal:
	extends "res://src/content/pigeon/mechanics/air_marshal.gd"

	func on_fight_enter(
		combat: Combat, unit: CombatUnit, entered: CombatUnit, params: MechanicParams
	) -> void:
		if entered.side == unit.side:
			Shell.offer(combat, entered)
			Standard.offer(combat, entered)
		super(combat, unit, entered, params)


class Drum:
	extends "res://tools/shop_trial/shift_cards.gd".Drum

	func arrive(
		combat: Combat, unit: CombatUnit, other: CombatUnit, params: MechanicParams
	) -> void:
		Shell.offer(combat, other)
		Standard.offer(combat, other)
		super(combat, unit, other, params)


class Gift:
	extends "res://src/content/mouse/mechanics/hand_me_down.gd"

	func on_death(combat: Combat, unit: CombatUnit, params: MechanicParams) -> void:
		var side := combat.bridge(unit.side)
		if not Uses.ready(side, CREST, 2) or side.state.has(GIFTS):
			super(combat, unit, params)
			return
		# A Sister can attack within a gift and cause another gift. Read the
		# outer resolution once, in event order, before paying its first two heirs.
		side.state[GIFTS] = true
		var first := combat.events.size()
		super(combat, unit, params)
		side.state.erase(GIFTS)
		var giver := -1
		for i: int in range(first, combat.events.size()):
			var event := combat.events[i]
			if event.get("side", -1) != side.index:
				continue
			if event.type == "trigger" and event.mechanic == "mouse_hand_me_down":
				giver = event.uid
			elif event.type == "buff" and giver >= 0 and event.source_uid == giver:
				if not Uses.ready(side, CREST, 2) or not Uses.spend(combat, side, CREST, 2):
					return
				side.add_renown(CoreUtil.to_int(event.slot), 2, null)
			elif event.type == "attack":
				giver = -1
