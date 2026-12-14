extends "res://src/table/buyer.gd"
## Keep the three original openings. At the wider market, each builds towards
## a different fight. Only the recorded seat does this, never its sparring partners.

const Formation := preload("res://src/table/grove_field_formation.gd")
const Keepsakes := preload("res://src/table/grove_keepsakes.gd")
const First := preload("res://src/table/first_spells.gd")
const Mail := preload("res://src/table/night_mail.gd")
const Hazard := preload("res://src/table/hazard_pay.gd")
const SHARPEN := &"sp_sharpen"

# Estimates in printed stat points. A fighter's place matters as much as its size.
# A Guard trades in front of an heir. A donor opens for Pile on. A raider
# wants the first swing on a rich slot, with an escort to reach the back row.
const LEADS := {
	BOARD:
	{
		&"badger_gate_warden": 23,
		&"badger_fury": 5,
		&"taunt": 6,
		&"thorn_thorns": 5,
	},
	PAIRS: {&"mouse_hand_me_down": 8, &"mouse_sister": 7},
	LEVELS:
	{
		&"cleave": 23,
		&"windfury": 14,
		&"badger_lance": 16,
		&"badger_oakfeller": 20,
		&"badger_tourney": 24,
		&"pigeon_campaigner": 6,
	},
}
const PARTNERS := {
	BOARD:
	{
		&"badger_sword_heir": 24,
		&"badger_sexton": 13,
		&"badger_lend_health": 6,
		&"badger_old_brock": 16,
		&"badger_greatsword": 8,
	},
	PAIRS:
	{
		&"mouse_pile_on": 8,
		&"mouse_fencing_master": 16,
		&"mouse_bodkin": 15,
		&"mouse_pikeman": 10,
		&"mouse_shift_drill": 15,
	},
	LEVELS:
	{
		&"pigeon_squadron_leader": 19,
		&"pigeon_lance_corporal": 7,
		&"badger_greatsword": 12,
		&"badger_lend_attack": 5,
	},
}

var _checked_route := false


func take_turn(session: GameSession, player: PlayerState, policy: String) -> void:
	_checked_route = false
	super(session, player, policy)


func _fit(card: UnitDef, roles: Dictionary) -> int:
	var score := 0
	var weights: Dictionary = roles[line]
	for effect: MechanicSpec in card.mechanics:
		if effect.id in weights:
			score += CoreUtil.to_int(weights[effect.id])
	return score


func _value(card: UnitDef) -> int:
	var worth := super(card) + _fit(card, LEADS) + _fit(card, PARTNERS)
	if line == PAIRS and card.has_tribe("Mouse"):
		worth += 3
	return worth


func _strength(unit: Unit) -> int:
	# Replacing a fighter keeps its slot and loses its permanent growth.
	var printed := (unit.def.attack + unit.def.health) * (2 if unit.golden else 1)
	return super(unit) - printed + unit.stats.own_attack() + unit.stats.own_health()


func _buy_best() -> bool:
	if not _checked_route:
		_checked_route = true
		if _take_route():
			return true
	# Pay for a favourite arriving tomorrow when it cannot fight today.
	if _send_for_later() or super():
		return true
	if me.tier < 4 or me.board_count() < 5:
		return false
	var budget := 4 if me.tier == game.config.max_tier else 2
	var cost := game.rules.refresh_cost(me)
	if CoreUtil.to_int(stats["rolls"]) >= budget or me.gold < cost + me.tier + 1:
		return false
	# Bank permanent growth before throwing away the shelf.
	var favourite := _best(PARTNERS if line == PAIRS else LEADS)
	if favourite != null:
		_cast(SHARPEN, favourite.uid)
	if me.gold < cost + me.tier + 1:
		return false
	stats["rolls"] += cost
	_act({"type": "refresh"})
	return true


## A route is worth paying for even with a weak first recruit. Only use the
## follower and price visible in this shop. A refresh ends the opportunity.
func _take_route() -> bool:
	if me.tier < 3 or me.hand.size() >= game.rules.hand_limit(me):
		return false
	var offer: Dictionary = Trial.economy(game, me).get("trail", {})
	if offer.is_empty():
		return false
	var slot := CoreUtil.to_int(offer["slot"])
	var follower := game.library.get_card(StringName(str(offer["id"])))
	var first := game.library.get_card(me.shop_units[slot])
	if (
		game.rules.unit_price(me, first) + CoreUtil.to_int(offer["price"]) > me.gold
		or not _wanted(follower)
	):
		return false
	_act({"type": "buy", "index": slot, "target": -1})
	_settle()
	# Reassess the actual shop, hand and price after any Recruit or triple.
	return true


func _wanted(card: UnitDef) -> bool:
	if _copies(card.id) >= 2:
		return true
	if _fit(card, LEADS) + _fit(card, PARTNERS) < 10:
		return false
	return not me.empty_slots().is_empty() or _value(card) > _strength(me.board[_weakest(me.board)])


func _send_for_later() -> bool:
	if Mail.ID not in me.shop_spells or me.health <= 13:
		return false
	var pick := -1
	var high := -1
	for slot: int in me.shop_units.size():
		var id := me.shop_units[slot]
		if id == PlayerState.NO_CARD:
			continue
		var card := game.library.get_card(id)
		var price := game.rules.unit_price(me, card)
		# On a developed board, defer an expensive upgrade if the saving
		# lets us afford another purchase and we can survive the wait.
		if (
			price <= me.gold
			and (me.health <= 23 or me.board_count() < 5 or price < 5 or me.gold >= price + 4)
		):
			continue
		if not _wanted(card):
			continue
		var score := _value(card)
		if score > high:
			pick = slot
			high = score
	return pick >= 0 and _cast(Mail.ID, pick)


## Reach tier two before the shop does. Spend the spare coin after buying
## two starters so the one we keep still earns the level discount.
func _barter() -> void:
	var bought: Array = stats["bought"]
	if me.tier != 1 or bought.size() < 2 or not _can_buy_spell(Trial.Market.Barter.ID):
		return
	var legal := Trial.Market.Barter.targets(game, me)
	var spare: Unit = null
	# Keep anyone as strong as a Hedge Knight, and anyone already growing.
	var weakest := 10
	for unit: Unit in me.board_units():
		var strength := _strength(unit)
		if (
			unit.uid not in legal
			or unit.def.tier != 1
			or unit.def.id not in bought
			or _copies(unit.def.id) > 1
			or _fit(unit.def, LEADS) + _fit(unit.def, PARTNERS) > 0
			or strength >= weakest
			or strength > _value(unit.def)
		):
			continue
		spare = unit
		weakest = strength
	if spare != null and _cast(Trial.Market.Barter.ID, spare.uid):
		_settle()


func _act(action: Dictionary) -> void:
	if action["type"] == "end_turn":
		if line == LEVELS:
			_barter()
		# Horn needs a gap behind the final Guard, including one wearing a Burr Coat.
		var horn := Keepsakes.chosen(me) == Keepsakes.HORN
		if horn:
			_finish_shop(true)
		for step: Dictionary in Formation.arrange(game, me):
			super(step)
		if not horn:
			_finish_shop(false)
	super(action)


func _best(roles: Dictionary, except: Unit = null) -> Unit:
	var best: Unit = null
	var high := 0
	for unit: Unit in me.board_units():
		var fit := _fit(unit.def, roles)
		if fit == 0 or unit == except:
			continue
		var score := _strength(unit) + fit
		if score > high:
			best = unit
			high = score
	return best


func _move(unit: Unit, slot: int) -> void:
	if unit != null and unit.slot != slot:
		_act({"type": "move", "from": unit.slot, "to": slot})


func _finish_shop(horn: bool) -> void:
	# Let another fighter swing while the Guard holds the far flank. In
	# the other openings, the escort needs to affect the first swing.
	var front := game.geometry.front[-1 if line == BOARD else 0]
	if line == BOARD and horn:
		# Two places behind this Guard. The heir and the Hopper can share.
		front = game.geometry.front[-2]
	var back := game.geometry.behind(front)[0]
	var lead := _best(LEADS)
	var partner := _best(PARTNERS, lead)
	_move(lead, front)
	_move(partner, back)
	# Both front neighbours can trigger the same heir, Pile on or Sortie.
	var other := _best(LEADS, lead)
	if other != partner:
		_move(other, game.geometry.in_front_of(back)[0 if line == BOARD else 1])
	if line == LEVELS:
		_invest(front, lead)
		if partner != null:
			for bound: BoundMechanic in partner.mechanics:
				if (
					bound.id == &"pigeon_lance_corporal"
					and game.recruit.ability_error(me, partner, bound).is_empty()
				):
					_act({"type": "ability", "uid": partner.uid, "mechanic": String(bound.id)})
	var favourite := partner if line == PAIRS else lead
	if favourite != null and favourite.slot >= 0:
		_cast(SHARPEN, favourite.uid)
		if line != BOARD and favourite.stats.own_health() >= favourite.stats.own_attack() + 4:
			_cast(First.ABOUT_TURN, favourite.uid)
	if lead != null and lead.slot >= 0 and line != LEVELS:
		_cast(First.BURR_COAT, lead.uid)
		if lead.has_mechanic(&"taunt") or lead.health() <= 10:
			_cast(Hazard.ID, lead.uid)


## Put the first Fallow where the first attacker will use it. With a full
## board, only sit out a cheap starter while there is Health to risk.
func _invest(front: int, lead: Unit) -> void:
	if (
		me.health <= 13
		or me.slots[front].renown >= 10
		or (lead != null and _fit(lead.def, LEADS) >= 10)
		or not _can_buy_spell(First.FALLOW)
	):
		return
	var empty := me.empty_slots()
	if empty.is_empty():
		var spare := _weakest(me.board)
		if (
			_strength(me.board[spare]) > 15
			or me.hand.size() + 2 > game.rules.hand_limit(me)
			or game.recruit.to_hand_error(me, spare) != ""
		):
			return
		_act({"type": "to_hand", "slot": spare})
		empty.append(spare)
	_move(me.board[front], empty[0])
	_cast(First.FALLOW, front)


func _can_buy_spell(id: StringName) -> bool:
	return (
		id in me.shop_spells
		and me.hand.size() < game.rules.hand_limit(me)
		and me.gold >= game.rules.spell_price(me, game.library.get_card(id))
	)


func _cast(id: StringName, target: int) -> bool:
	if not _can_buy_spell(id):
		return false
	_act({"type": "buy", "spell": true, "index": me.shop_spells.find(id)})
	_act({"type": "play", "hand": me.hand.size() - 1, "target": target})
	return true
