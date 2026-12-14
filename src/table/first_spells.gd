extends Mechanic
## Play's early spell pool. An enchantment is one granted keyword, so a triple
## carries each spell once and a saved opponent needs no extra fight state.

const ABOUT_TURN := &"about-turn"
const BURR_COAT := &"burr-coat"
const FALLOW := &"fallow"
const IDS := [ABOUT_TURN, BURR_COAT, FALLOW]

const SWAP := &"core_about_turn"
const COAT := &"core_burr_coat"
const MARK := &"core_fallow"
const ENCHANT := &"core_enchant"
const SOW := &"core_sow"
const GRANTS: Dictionary[StringName, StringName] = {ABOUT_TURN: SWAP, BURR_COAT: COAT}
const THORNS := 4
const RENOWN := 5
const CARDS := [
	{
		"id": ABOUT_TURN,
		"name": "About Turn",
		"kind": "spell",
		"tier": 1,
		"cost": 1,
		"effects": [{"mechanic": ENCHANT}],
		"text": "Next fight, swap a starting unit’s own Attack and Health.",
		"reminders":
		[
			"Renown and borrowed stats stay put. The unit keeps at least 1 Health.",
			"The swap ends when the unit dies.",
		],
	},
	{
		"id": BURR_COAT,
		"name": "Burr Coat",
		"kind": "spell",
		"tier": 1,
		"cost": 1,
		"effects": [{"mechanic": ENCHANT}],
		"text": "Give a unit Guard and Thorns %d for the next fight." % THORNS,
		"reminders": ["taunt", "Deal %d extra damage to each attacker before it hits." % THORNS],
	},
	{
		"id": FALLOW,
		"name": "Fallow",
		"kind": "spell",
		"tier": 2,
		"cost": 2,
		"effects": [{"mechanic": SOW}],
		"text": "If this slot starts the next fight empty, it gains %d Renown next turn." % RENOWN,
		"reminders": ["renown", "Choose an empty slot. It can fill during the fight."],
	},
]


static func install(content: GameContent) -> void:
	var registry := content.registry
	registry.register(ENCHANT, Enchant.new())
	registry.register(SOW, Sow.new())
	registry.register(SWAP, new())
	registry.register(COAT, Coat.new())
	registry.register(MARK, Mechanic.new())
	content.display[String(ENCHANT)] = {"hidden": true}
	content.display[String(SOW)] = {"hidden": true}
	content.display[String(SWAP)] = {
		"name": "About Turn",
		"reminder": "If this starts the next fight, swap its own Attack and Health until it dies.",
	}
	# Show Guard and the combined Thorns amount through their normal entries.
	content.display[String(COAT)] = {"hidden": true}
	content.display[String(MARK)] = {
		"name": "Fallow",
		"icon": "renown",
		"slot_label": "+%d Renown" % RENOWN,
		"occupied_label": "No harvest",
		"reminder": "Start the next fight with this slot empty to earn %d Renown here." % RENOWN,
	}
	var before := content.library.errors.size()
	content.library.add_cards(CARDS, registry)
	content.errors.append_array(content.library.errors.slice(before))
	for id: StringName in IDS:
		content._card_reminders[String(id)] = Array(content.library.get_card(id).reminders)


## Recruit._play_error, legal actions and both drag origins use the same list.
static func targets(player: PlayerState, id: StringName) -> Array[int]:
	var choices: Array[int] = []
	if id == FALLOW:
		for slot: int in player.empty_slots():
			if MARK not in player.slots[slot].keywords:
				choices.append(slot)
	elif id in GRANTS:
		for unit: Unit in player.board_units():
			if not unit.has_mechanic(GRANTS[id]):
				choices.append(unit.uid)
	return choices


## After end-of-turn grants and merges. From now on, marks are already earned.
## Combat summons, steps from hand and returns cannot change the verdict.
static func finish(ctx: RecruitContext) -> void:
	for unit: Unit in ctx.player.board_units():
		if MARK in ctx.player.slots[unit.slot].keywords:
			ctx.slot_clear_keyword(unit.slot, MARK, null)


## Before the next shop and its start-of-turn effects. Leave all other sources
## of Guard, Thorns and slot keywords intact, even on a newly formed golden.
static func begin(ctx: RecruitContext) -> void:
	var player := ctx.player
	var refresh := false
	for unit: Unit in player.all_cards() + player.waiting_pile:
		for i: int in range(unit.mechanics.size() - 1, -1, -1):
			var bound := unit.mechanics[i]
			if bound.granted and bound.id in [SWAP, COAT]:
				unit.mechanics.remove_at(i)
				refresh = true
	if refresh:
		ctx.session.recruit.refresh_auras(player)
	for slot: int in player.slots.size():
		if MARK in player.slots[slot].keywords:
			ctx.slot_clear_keyword(slot, MARK, null)
			ctx.add_renown(slot, RENOWN, null)


## Forecast starting stats for gifts and loans. A marked reservist steps
## in after the opening swap and keeps its printed sides.
static func opening(unit: Unit) -> StatBlock:
	if unit.slot >= 0 and unit.has_mechanic(SWAP):
		return swapped(unit.stats)
	var own := unit.stats.duplicate_block()
	own.end_turn()
	return own


## The same copy for a drag preview and the opening fight frame. Only the unit’s
## own stats change sides. The combat runner refreshes all auras after setup.
static func swapped(stats: StatBlock) -> StatBlock:
	var own := stats.duplicate_block()
	own.end_turn()
	var result := StatBlock.of(own.own_health(), maxi(1, own.own_attack()), own.stat_max)
	result.renown = stats.renown
	result.aura_attack = stats.aura_attack
	result.aura_health = stats.aura_health
	return result


func on_combat_begin(_combat: Combat, unit: CombatUnit, _params: MechanicParams) -> void:
	# Root returns a copy of the recruit and preserves the starter flag.
	if unit.starting and unit.returns == 0:
		unit.stats = swapped(unit.stats)


class Enchant:
	extends Mechanic

	func play_target(_params: MechanicParams) -> Target:
		return Target.FRIENDLY_UNIT

	func on_played(ctx: RecruitContext, spell: Unit, target: Unit, _params: MechanicParams) -> void:
		if ctx.trigger(spell, ENCHANT):
			ctx.give_keyword(target, GRANTS[spell.def.id], spell)


class Sow:
	extends Mechanic

	func play_target(_params: MechanicParams) -> Target:
		return Target.SLOT

	func on_played(
		ctx: RecruitContext, spell: Unit, _target: Unit, _params: MechanicParams
	) -> void:
		if ctx.trigger(spell, SOW):
			ctx.slot_keyword(ctx.target_index, MARK, spell)


class Coat:
	extends Mechanic

	func has_aura() -> bool:
		return true

	func aura_keywords(
		_view: AuraContext, source: int, target: int, _params: MechanicParams
	) -> Array[StringName]:
		if source == target:
			return [&"taunt"]
		return []

	func aura_grants(
		_view: AuraContext, source: int, target: int, _params: MechanicParams
	) -> Array[Dictionary]:
		if source == target:
			return [{"mechanic": "thorn_thorns", "amount": THORNS}]
		return []
