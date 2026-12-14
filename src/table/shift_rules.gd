extends Rules
## A paid upgrade consumes the savings on this tier. Waiting alone never changes the price.

const STEP := 2
const CAP := 4

var income_limit := 0
var purchases: Dictionary[int, Array] = {}
var _saved: Dictionary[int, int] = {}
var _opening_tier: Dictionary[int, int] = {}


## Only Play limits the guaranteed coins. Apply board bonuses after that limit.
func income(player: PlayerState, turn: int, used: Array[Unit] = []) -> int:
	if income_limit <= 0:
		return super(player, turn, used)
	var base := mini(income_limit, super(null, turn))
	return ask(INCOME, base, player, null, used)


func begin(player: PlayerState) -> void:
	_opening_tier[player.id] = player.tier
	purchases[player.id] = []


func finish(player: PlayerState) -> void:
	_saved[player.id] = _credit(player) + _saving(player)["pending"]


func upgrade_cost(player: PlayerState, used: Array[Unit] = []) -> int:
	if player.tier >= config.max_tier:
		return -1
	var base := config.upgrade_costs[player.tier - 1] - _credit(player)
	return ask(UPGRADE_COST, base, player, null, used)


func state(player: PlayerState) -> Dictionary:
	var savings := {
		"saved": _credit(player),
		"step": STEP,
		"cap": CAP,
		"levelled": _levelled(player),
		"max_tier": player.tier >= config.max_tier,
	}
	savings.merge({"pending": 0} if player.turn_ended else _saving(player))
	return savings


## What this formation would lose before the Discover pick. Keep the hand in
## call order and let reserve_limit see the board without its Quartermaster.
func saving_lost_without(player: PlayerState, starter: Unit) -> int:
	if player.turn_ended or starter.slot < 0 or player.board[starter.slot] != starter:
		return 0
	var pending := CoreUtil.to_int(_saving(player).pending)
	if pending == 0:
		return 0
	var after := PlayerState.new()
	after.id = player.id
	after.tier = player.tier
	after.hand = player.hand
	after.board = player.board.duplicate()
	after.board[starter.slot] = null
	return pending - CoreUtil.to_int(_saving(after).pending)


func _levelled(player: PlayerState) -> bool:
	return player.tier != _opening_tier.get(player.id, player.tier)


func _credit(player: PlayerState) -> int:
	return 0 if _levelled(player) else _saved.get(player.id, 0)


## Show one qualifying recruit. Tied tiers keep the first in board then call order.
func _saving(player: PlayerState) -> Dictionary:
	if _levelled(player) or player.tier >= config.max_tier or player.board_count() == 0:
		return {"pending": 0}
	var room := CAP - _credit(player)
	var bought: Array = purchases.get(player.id, [])
	if room == 0 or bought.is_empty():
		return {"pending": 0}
	var best := 0
	var recruit: Unit
	for unit: Unit in player.board_units():
		if unit.uid in bought and unit.def.tier > best:
			best = unit.def.tier
			recruit = unit
	# Count only the reservists who could answer a call, in the fight's hand order.
	# Eligibility is visible before combat and independent of how many allies die.
	var calls := reserve_limit(player)
	for unit: Unit in player.hand:
		if calls <= 0 or best >= STEP:
			break
		if unit.is_spell() or CombatUnit.from_unit(unit, -1, 0).query(Mechanic.Q_RESERVE, 0) == 0:
			continue
		calls -= 1
		if unit.uid in bought and unit.def.tier > best:
			best = unit.def.tier
			recruit = unit
	if recruit == null:
		return {"pending": 0}
	return {
		"pending": mini(room, mini(STEP, best)),
		"recruit": recruit.def.name,
		"in_reserve": recruit in player.hand,
	}
