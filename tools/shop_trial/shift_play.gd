extends RefCounted
## Read what can still be done, even after a different purchase, a swap or a refresh.

const Spells := preload("res://tools/shop_trial/shift_spells.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Guard := preload("res://src/content/pigeon/mechanics/guard_post.gd")
const FIGHT := "Click the crossed swords at bottom right to fight."


static func current(flow: GameFlow, other: bool) -> Dictionary:
	var me := flow.human()
	var id := &"horde-runner" if other else &"husk-sentry"
	var card := flow.content.library.get_card(id)
	var target: Unit
	var spell := false
	for unit: Unit in me.hand:
		if unit.def.id == id:
			target = unit
		if unit.def.id == Spells.ID:
			spell = true
	var can_buy := me.hand.size() < flow.session.rules.hand_limit(me)
	var offered := Spells.ID in me.shop_spells and me.gold >= 2 and can_buy
	if target != null and Spells.loaned(target):
		return _ready_to_fight(flow, other)
	if target == null:
		for unit: Unit in me.board_units():
			if unit.def.id == id:
				var action := FIGHT
				if (
					can_buy
					and (spell or offered or Spells.loaned(unit))
					and not unit.worked_this_turn
				):
					action = "Click the swords to fight, or drag %s back to your hand." % card.name
				var watch := "The Sentry starts here. Can it still take over a fallen ally’s post?"
				if other:
					watch = "Each time the runner dies, watch which Mouse gets its Attack."
				return {"title": "Start on the board", "action": action, "watch": watch}
		if id in me.shop_units and can_buy and me.gold >= flow.session.rules.unit_price(me, card):
			if spell or offered:
				return _buy(me, id, other, spell)
	elif spell and target.uid in Spells.targets(me):
		return {
			"title": "Cast Second Shift",
			"action": "Drag Second Shift onto %s. Both cards are in your hand." % card.name,
			"watch": "Leave the unit in hand. It can take a fallen ally’s place this fight."
		}
	elif offered:
		var action := "Double-click Second Shift, the top spell on the left, to buy it for 2 gold."
		var watch := "Or put the Sentry on the board. Can it use the same post as the Scout?"
		if other:
			action = "Drag the runner to the front left, or double-click Second Shift at top left."
			if me.board[0] != null:
				action = "Deploy the runner, or double-click Second Shift at top left for 2 gold."
			watch = "The runner could take the first fallen ally’s slot. Who might that be?"
			if _page_and_scout(me):
				watch = "If Needle Page falls first, the runner could step in before the Scout dies."
		return {"title": "Hold or deploy?", "action": action, "watch": watch}
	return {
		"title": "Try your picks",
		"action": FIGHT,
		"watch": "Press Esc and choose Replay from turn 7 to try the same shop again."
	}


static func _buy(me: PlayerState, id: StringName, other: bool, spell: bool) -> Dictionary:
	var name := "Horde-runner" if other else "Husk Sentry"
	var action := "Double-click %s in the shop to buy it into your hand." % name
	if other and me.shop_units.find(id) == 0:
		action = "Double-click Horde-runner, the first shop unit, to buy it into your hand."
	elif not other and me.shop_units.find(id) == 1:
		action = "Double-click Husk Sentry, the second shop unit, to buy it into your hand."
	var watch := "Second Shift gives it Reserve for one fight. Can it take the Scout’s post?"
	if other:
		watch = "This Locust passes its Attack to a Mouse. Does it need Reserve to help?"
	if spell:
		watch = "You have the spell. Keep the unit in your hand so you can cast it."
	return {
		"title": "Who gets the gift?" if other else "Share a Guard post?",
		"action": action,
		"watch": watch
	}


static func _page_and_scout(me: PlayerState) -> bool:
	return (
		me.board[1] != null
		and me.board[1].def.id == &"needle-page"
		and me.board[2] != null
		and me.board[2].def.id == &"hedgerow-scout"
	)


static func _ready_to_fight(flow: GameFlow, other: bool) -> Dictionary:
	var me := flow.human()
	var action := "Leave it in hand. Click the crossed swords at bottom right to fight."
	var saving: int = Trial.economy(flow.session, me)["pending"]
	var price := flow.session.rules.upgrade_cost(me)
	if saving > 0 and price > 0 and me.gold >= price:
		action = (
			"Keep it in hand. Level for %d gold now or %d next turn? Click the swords to fight."
			% [price, price - saving]
		)
	var watch := "Look for the first friendly death. Which slot does your reservist take?"
	if other and _page_and_scout(me):
		watch = "Does the runner replace Needle Page or the Scout? Watch where its Attack goes."
	elif (
		Guard.post_of(me.slots) == 2
		and me.board[2] != null
		and me.board[2].def.id == &"hedgerow-scout"
		and me.board[1] != null
		and me.board[1].def.id == &"colour-sergeant"
	):
		watch = "If the Scout falls first, watch the Sentry take its post and earn Renown."
	return {"title": "Ready in Reserve", "action": action, "watch": watch}
