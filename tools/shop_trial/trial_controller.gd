extends GameController

const Trial := preload("res://tools/shop_trial/trial_recruit.gd")


func _show_recruit(message: String, events: Array = []) -> void:
	var state := ViewAdapter.recruit_state(flow, message, events)
	var trial := flow.session.recruit as Trial
	if trial == null:
		recruit.show_state(state)
		return
	if trial.mode == Trial.STAMPED:
		for zone: String in ["hand", "waiting_pile"]:
			var cards: Array = state[zone]
			var units := flow.human().hand if zone == "hand" else flow.human().waiting_pile
			for i: int in units.size():
				var tier := units[i].counter(&"trial_tier")
				if tier > 0:
					cards[i]["text"] = "Discover a tier %d unit." % tier
					cards[i]["name"] = "Tier %d reward" % tier
					cards[i]["trial_tier"] = tier
	else:
		var offers: Array = state["shop_units"]
		for i: int in trial.visitors.get(0, []):
			if offers[i] != null:
				var tips: Array = offers[i]["reminders"]
				tips.append("Visitor: Refresh replaces this with a regular offer.")
	recruit.show_state(state)
	for zone: String in ["shop", "hand"]:
		var cards: Array = state["shop_units" if zone == "shop" else "hand"]
		for i: int in cards.size():
			var node := recruit.node_for(zone, i)
			if node == null:
				continue
			var old := node.get_node_or_null("TrialMark")
			if old != null:
				node.remove_child(old)
				old.queue_free()
			var data := CoreUtil.to_dict(cards[i])
			if data.has("trial_tier"):
				_mark(node, "Tier %d" % data["trial_tier"], -19)
			elif zone == "shop" and i in trial.visitors.get(0, []):
				_mark(node, "Visitor", -42)


func _mark(card: Control, words: String, top: float) -> void:
	var center := card.size.x / 2.0
	var mark := GlassUi.title(card, words, center, top, 22, Color("b9f2dd"))
	mark.name = "TrialMark"
	mark.stroke_width = 5
	mark.stroke_colour = Color("132925")
	mark.refresh()
