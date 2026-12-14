extends "res://src/table/buyer.gd"
## A full-game opponent. Bury weak offers, lead with Seed and let the heap
## change which cards are worth keeping. No advance knowledge of the next shop.

const LINE := "compost"
const Compost := preload("res://src/content/thorn/lib/compost_rules.gd")
const Cart := preload("res://src/table/leafmould.gd")
const Late := preload("res://src/table/late_spells.gd")


func _value(card: UnitDef) -> int:
	var score := super(card)
	var heap: CardHeap = me.heaps.get(Compost.HEAP)
	var size := heap.size() if heap != null else 0
	for effect: MechanicSpec in card.mechanics:
		match effect.id:
			&"thorn_seed":
				score += 15 if &"locust_molt" in card.keywords else 6
			&"thorn_bury_gold", &"thorn_bury_feed", &"thorn_sweetbriar":
				score += 14
			Cart.TAKE:
				score += 10 if size >= Cart.COST - 1 else 3
			&"thorn_grow", &"thorn_ivy", &"thorn_briar_king":
				score += 2 * mini(10, size)
			&"thorn_root", &"thorn_grove_hedge", &"thorn_old_stump":
				score += 12 if size > 0 else 3
	return score


func _strength(unit: Unit) -> int:
	var printed := (unit.def.attack + unit.def.health) * (2 if unit.golden else 1)
	return super(unit) + unit.stats.own_attack() + unit.stats.own_health() - printed


func _buy_best() -> bool:
	if _take_toll() or _bury() or super() or _load_cart():
		return true
	if me.tier >= 2 and me.board_count() >= 5 and me.gold >= game.rules.refresh_cost(me) + 4:
		if CoreUtil.to_int(stats["rolls"]) < 2:
			stats["rolls"] += 1
			_act({"type": "refresh"})
			return true
	_arrange()
	return false


## Check before Bury breaks the row. Pay at most one extra gold for the two
## entries, keeping a marked route, a better neighbour or a third copy intact.
func _take_toll() -> bool:
	var offer := me.shop_spells.find(Late.HEDGE_TOLL)
	if offer < 0 or me.hand.size() >= game.rules.hand_limit(me):
		return false
	var cost := game.rules.spell_price(me, game.library.get_card(Late.HEDGE_TOLL))
	if me.gold < cost:
		return false
	var trail: Dictionary = {}
	if game.rules is Trial.Trail:
		trail = Trial.economy(game, me).get("trail", {})
	var best := 0
	if me.empty_slots().is_empty():
		best = _strength(me.board[_weakest(me.board)])
	var pick := -1
	for slot: int in Late.targets(me, Late.HEDGE_TOLL, game.geometry):
		if not trail.is_empty() and absi(slot - CoreUtil.to_int(trail["slot"])) <= 1:
			continue
		var card := game.library.get_card(me.shop_units[slot])
		var score := _value(card)
		if score <= best or cost > game.rules.unit_price(me, card) + 1:
			continue
		if not _needs_compost(card) or _keep_offer(slot - 1, score) or _keep_offer(slot + 1, score):
			continue
		best = score
		pick = slot
	if pick < 0:
		return false
	_act({"type": "buy", "spell": true, "index": offer})
	_act({"type": "play", "hand": me.hand.size() - 1, "target": pick})
	_settle()
	return true


func _keep_offer(slot: int, score: int) -> bool:
	var id := me.shop_units[slot]
	return _copies(id) >= 2 or _value(game.library.get_card(id)) > score


## Sweetbriar hears the two entries only if already in play. The recruit
## itself can still Grow or spend them when the fight starts.
func _needs_compost(card: UnitDef) -> bool:
	var heap: CardHeap = me.heaps.get(Compost.HEAP)
	var size := heap.size() if heap != null else 0
	for unit: Unit in me.board_units():
		for effect: BoundMechanic in unit.hooks():
			if effect.id == &"thorn_sweetbriar" or _uses_heap(effect.id, effect.params, size):
				return true
	for spec: MechanicSpec in card.mechanics:
		if _uses_heap(spec.id, spec.params, size):
			return true
	return false


static func _uses_heap(id: StringName, params: MechanicParams, size: int) -> bool:
	match id:
		Cart.TAKE:
			return size < Cart.COST
		&"thorn_grow":
			return true
		&"thorn_root":
			return size < params.num(&"cost")
		&"thorn_old_stump":
			return size == 0
	return false


func _bury() -> bool:
	var pick := {}
	var worst := 17
	for action: Dictionary in game.legal_actions(me.id):
		if action.get("mechanic") not in ["thorn_bury_gold", "thorn_bury_feed"]:
			continue
		var id := me.shop_units[CoreUtil.to_int(action["target"])]
		var score := _value(game.library.get_card(id))
		if score < worst and _copies(id) < 2:
			worst = score
			pick = action
	if pick.is_empty():
		return false
	_act(pick)
	return true


## A paid upgrade to the formation takes priority. Once the ordinary buyer
## would refresh or pass, send the best remaining high-tier offer home.
func _load_cart() -> bool:
	var can_bury := false
	for unit: Unit in me.board_units():
		if unit.has_mechanic(Cart.BURY):
			can_bury = true
			break
	if not can_bury:
		return false
	var pick := {}
	var best := -1
	var highest := 0
	for action: Dictionary in game.legal_actions(me.id):
		if action.get("mechanic") != Cart.BURY:
			continue
		var card := game.library.get_card(me.shop_units[CoreUtil.to_int(action.target)])
		var score := _value(card)
		if card.tier > highest or (card.tier == highest and score > best):
			pick = action
			highest = card.tier
			best = score
	if pick.is_empty():
		return false
	_act(pick)
	return true


func _arrange() -> void:
	var first: Unit = null
	var support: Unit = null
	for unit: Unit in me.board_units():
		if unit.has_mechanic(&"thorn_seed") and (first == null or unit.health() < first.health()):
			first = unit
		if unit.has_mechanic(&"thorn_grove_hedge"):
			support = unit
		elif support == null and unit.has_mechanic(&"thorn_ivy"):
			support = unit
	var front := game.geometry.front[0]
	if first != null and first.slot != front:
		_act({"type": "move", "from": first.slot, "to": front})
	var behind := game.geometry.behind(front)[0]
	if support != null and support.slot != behind:
		_act({"type": "move", "from": support.slot, "to": behind})
