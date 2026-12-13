extends "res://tools/shop_trial/buyer.gd"
## Two opponents in the full game. Use the normal upgrade and triple decisions,
## but keep a bench, buy a one-fight replacement and look for a post to share.

const LINE := "relief"
const Spell := preload("res://tools/shop_trial/shift_spells.gd")
const Post := preload("res://src/content/pigeon/mechanics/guard_post.gd")
const STARTERS := 5


func _value(card: UnitDef) -> int:
	var worth := super(card)
	for effect: MechanicSpec in card.mechanics:
		match effect.id:
			&"pigeon_grenadier":
				worth += 12 if Post.post_of(me.slots) < 0 else 3
			&"mouse_hand_me_down":
				for other: Unit in me.board_units():
					if other.def.has_tribe("Mouse"):
						worth += card.attack
						break
			&"locust_molt":
				worth += card.attack + 3
			&"mouse_shift_drill", &"pigeon_shift_colours", &"mouse_pile_on":
				worth += mini(6, me.board_count())
	return worth


func _strength(unit: Unit) -> int:
	# Keep permanent growth. A place on a renowned slot can make any recruit look good.
	var extra := unit.stats.own_attack() + unit.stats.own_health()
	extra -= (unit.def.attack + unit.def.health) * (2 if unit.golden else 1)
	return super(unit) + extra


func _buy_best() -> bool:
	_claim_post()
	if _buy_relief() or super():
		return true
	# Once the first line is established, spend at most two rolls looking for
	# a post. Never search with too little left to buy a tier 3 unit.
	var cost := game.rules.refresh_cost(me)
	if (
		me.tier >= 3
		and me.board_count() >= STARTERS
		and Post.post_of(me.slots) < 0
		and CoreUtil.to_int(stats["rolls"]) < 2
		and me.gold >= cost + 4
	):
		stats["rolls"] += 1
		_act({"type": "refresh"})
		return true
	return false


func _claim_post() -> void:
	if Post.post_of(me.slots) >= 0:
		return
	var best := -1
	var choice := {}
	for action: Dictionary in game.legal_actions(me.id):
		if action.get("mechanic") != "pigeon_grenadier":
			continue
		var slot: int = action["target"]
		var unit := me.board[slot]
		if unit == null:
			continue
		var score := 2 * me.slots[slot].renown + unit.attack()
		if unit.has_death_effect():
			score += 7
		if score > best:
			best = score
			choice = action
	if not choice.is_empty():
		_act(choice)


func _buy_relief() -> bool:
	var spell := me.shop_spells.find(Spell.ID)
	if spell < 0 or me.board_count() < STARTERS or me.hand.size() + 2 > game.rules.hand_limit(me):
		return false
	var room := game.rules.reserve_limit(me)
	for unit: Unit in me.hand:
		if unit.has_mechanic(Spell.RESERVE) or Spell.loaned(unit):
			room -= 1
	if room <= 0:
		return false
	var cash := me.gold - game.rules.spell_price(me, game.library.get_card(Spell.ID))
	var best := -1
	var pick := -1
	for i: int in me.shop_units.size():
		var id := me.shop_units[i]
		if id == PlayerState.NO_CARD or _copies(id) >= 2:
			continue
		var card := game.library.get_card(id)
		if card.keywords.has(Spell.RESERVE) or game.rules.unit_price(me, card) > cash:
			continue
		# The unit setting the post has to start on the board.
		if card.mechanics.any(
			func(effect: MechanicSpec) -> bool: return effect.id == &"pigeon_grenadier"
		):
			continue
		var score := _value(card) + card.attack
		if score > best:
			best = score
			pick = i
	if pick < 0:
		return false
	var chosen := me.shop_units[pick]
	var before := me.hand.duplicate()
	_act({"type": "buy", "index": pick, "target": -1})
	# A recruit can add other cards. Find the new unit and check room again
	# before buying the spell. An intervening choice takes precedence.
	if me.recruit_choices.is_empty() and me.discover_options.is_empty():
		for target: Unit in me.hand:
			if target in before or target.def.id != chosen or target.uid not in Spell.targets(me):
				continue
			if me.hand.size() < game.rules.hand_limit(me):
				_act({"type": "buy", "spell": true, "index": spell, "target": -1})
				_act({"type": "play", "hand": me.hand.size() - 1, "target": target.uid})
			break
	_settle()
	return true


func _play_one() -> bool:
	var calls := game.rules.reserve_limit(me) if me.board_count() >= STARTERS else 0
	var pick := -1
	for i: int in me.hand.size():
		var unit := me.hand[i]
		if unit.is_spell():
			if unit.def.id == UnitLibrary.TRIPLE_REWARD_ID:
				_act({"type": "play", "hand": i})
				return true
			continue
		if calls > 0 and (unit.has_mechanic(Spell.RESERVE) or Spell.loaned(unit)):
			calls -= 1
			continue
		if pick < 0 or _strength(unit) > _strength(me.hand[pick]):
			pick = i
	if pick < 0:
		return false
	var empty := me.empty_slots()
	if empty.is_empty():
		var weakest := _weakest(me.board)
		if _strength(me.hand[pick]) <= _strength(me.board[weakest]):
			return false
		_act({"type": "sell", "slot": weakest})
	else:
		_act({"type": "play", "hand": pick, "slot": empty[0]})
	return true
