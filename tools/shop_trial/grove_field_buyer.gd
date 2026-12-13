extends "res://tools/shop_trial/buyer.gd"
## A full-game opponent. Bury weak offers, lead with Seed and let the heap
## change which cards are worth keeping. No advance knowledge of the next shop.

const LINE := "compost"
const Compost := preload("res://src/content/thorn/lib/compost_rules.gd")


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
			&"thorn_grow", &"thorn_ivy", &"thorn_briar_king":
				score += 2 * mini(10, size)
			&"thorn_root", &"thorn_grove_hedge", &"thorn_old_stump":
				score += 12 if size > 0 else 3
	return score


func _strength(unit: Unit) -> int:
	var printed := (unit.def.attack + unit.def.health) * (2 if unit.golden else 1)
	return super(unit) + unit.stats.own_attack() + unit.stats.own_health() - printed


func _buy_best() -> bool:
	if _bury() or super():
		return true
	if me.tier >= 2 and me.board_count() >= 5 and me.gold >= game.rules.refresh_cost(me) + 4:
		if CoreUtil.to_int(stats["rolls"]) < 2:
			stats["rolls"] += 1
			_act({"type": "refresh"})
			return true
	_arrange()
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
