extends "res://tools/shop_trial/buyer.gd"
## Several fighters get back up. Give them the first attacks, let the
## Sergeant reward their slots and put a Skin-shedder between two of them.

const POLICY := "procession"
const Compost := preload("res://src/content/thorn/lib/compost_rules.gd")


func _value(card: UnitDef) -> int:
	var score := super(card)
	if &"locust_molt" in card.keywords:
		score += 17
		if &"thorn_seed" in card.keywords:
			score += 5
	for effect: MechanicSpec in card.mechanics:
		match effect.id:
			&"thorn_root":
				var heap: CardHeap = me.heaps.get(Compost.HEAP)
				score += 14 if heap != null and heap.size() > 0 else 4
			&"thorn_coppicer", &"locust_shed", &"thorn_grove_hedge":
				score += 22
			&"locust_veteran", &"pigeon_shift_colours", &"locust_tide_end_turn":
				score += 14
			&"locust_glean", &"locust_plague":
				score += 10
	return score


func _strength(unit: Unit) -> int:
	var printed := (unit.def.attack + unit.def.health) * (2 if unit.golden else 1)
	return super(unit) - printed + unit.stats.own_attack() + unit.stats.own_health()


func _buy_best() -> bool:
	if super():
		return true
	if me.board_count() >= 5 and me.gold >= game.rules.refresh_cost(me) + 4:
		if CoreUtil.to_int(stats["rolls"]) < 2:
			stats["rolls"] += 1
			_act({"type": "refresh"})
			return true
	_arrange()
	return false


## Keep their order between shops. The first back slot touches the first
## two attackers, even with no Guard post and nothing in reserve.
func _arrange() -> void:
	var starters: Array[Unit] = []
	var trainers: Array[Unit] = []
	var shed: Unit = null
	for unit: Unit in me.board_units():
		if unit.has_mechanic(&"locust_molt") or unit.has_mechanic(&"thorn_root"):
			starters.append(unit)
		elif unit.has_mechanic(&"locust_shed"):
			shed = unit
		elif unit.has_mechanic(&"pigeon_shift_colours") or unit.has_mechanic(&"thorn_grove_hedge"):
			trainers.append(unit)
	if starters.is_empty() and shed == null:
		return
	var front := game.geometry.front
	if shed != null:
		_move(shed, front[1])
	var next := 0
	for unit: Unit in starters:
		if shed != null and next == 1:
			next += 1
		if next == front.size():
			break
		_move(unit, front[next])
		next += 1
	for i: int in mini(trainers.size(), game.geometry.back.size()):
		_move(trainers[i], game.geometry.back[i])


func _move(unit: Unit, target: int) -> void:
	if unit.slot != target:
		_act({"type": "move", "from": unit.slot, "to": target})
