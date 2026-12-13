extends "res://tools/shop_trial/shift_buyer.gd"
## A practice rival who opens one slot deliberately. Keep a regular substitute,
## put the first attack on the Guard post and make the opponent choose who trades.

const POLICY := "understudy"
const Choice := preload("res://tools/shop_trial/grove_choice.gd")
const Formation := preload("res://tools/shop_trial/grove_field_formation.gd")


func _value(card: UnitDef) -> int:
	var worth := card.attack + card.health
	if Spell.RESERVE in card.keywords:
		worth += 3
	for effect: MechanicSpec in card.mechanics:
		match effect.id:
			&"pigeon_grenadier":
				worth += 9 if Post.post_of(me.slots) < 0 else 0
			&"pigeon_shift_colours", &"pigeon_group_captain", &"pigeon_air_marshal":
				worth += 6
	return worth


## A Territorial bought early can fight right away. Once the other five can
## hold the line, pull it back before spending more on the same job.
func _buy_relief() -> bool:
	if (
		me.board_count() < STARTERS
		or me.hand.size() >= game.rules.hand_limit(me)
		or Choice.waiting(me) != null
	):
		return false
	if me.board_count() > STARTERS:
		for starter: Unit in me.board_units():
			if Choice.reserve(starter) and game.recruit.to_hand_error(me, starter.slot) == "":
				_act({"type": "to_hand", "slot": starter.slot})
				_settle()
				return true
	# A full board's weakest starter can easily outscore a cheap eighth fighter.
	var pick := -1
	var price := me.gold
	for i: int in me.shop_units.size():
		var id := me.shop_units[i]
		if id == PlayerState.NO_CARD or _copies(id) >= 2:
			continue
		var card := game.library.get_card(id)
		var cost := game.rules.unit_price(me, card)
		if Spell.RESERVE in card.keywords and cost <= price:
			pick = i
			price = cost
	if pick >= 0:
		_act({"type": "buy", "index": pick, "target": -1})
		_settle()
		return true
	# The relief buyer checks the new recruit before buying and immediately
	# casting Second Shift. Do not buy another spell while a reservist waits.
	return super()


func _claim_post() -> void:
	if Post.post_of(me.slots) >= 0:
		return
	for action: Dictionary in game.legal_actions(me.id):
		if action.get("mechanic") == "pigeon_grenadier" and action.target == game.geometry.front[0]:
			_act(action)
			return


func _act(action: Dictionary) -> void:
	if action.type == "end_turn":
		for step: Dictionary in Formation.arrange(game, me):
			super(step)
		if Choice.waiting(me) != null and Choice.Keepsakes.chosen(me) != Choice.Keepsakes.STANDARD:
			var first := _leader()
			var front := game.geometry.front[0]
			if first != null and first.slot != front:
				super({"type": "move", "from": first.slot, "to": front})
	super(action)


## Prefer a hard, fragile hit. A return or a summon can fill the slot before
## the bench gets a chance. Last Standard has its own choice of donor above.
func _leader() -> Unit:
	var best: Unit = null
	var high := 0
	for unit: Unit in me.board_units():
		if (
			unit.has_mechanic(&"locust_molt")
			or unit.has_mechanic(&"thorn_root")
			or unit.has_mechanic(&"pigeon_shift_colours")
			or unit.has_mechanic(&"pigeon_air_marshal")
			or Choice.summons_heir(game, unit)
		):
			continue
		var score := 2 * Choice.own(unit) - unit.stats.own_health()
		if best == null or score > high:
			best = unit
			high = score
	return best
