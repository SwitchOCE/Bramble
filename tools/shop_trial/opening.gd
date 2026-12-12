extends RefCounted
## Fixed starts are played from seed with normal opponents, commands and gold.
## Stop just before GameController starts the requested turn.

const SEEDS := {2: 4, 4: 322}


static func prepare(flow: GameFlow, turn: int) -> String:
	for t: int in range(1, turn):
		flow.start_round()
		var actions: Array = []
		if turn == 2:
			actions = [&"hedgerow-scout", &"hedgerow-scout"]
		elif t == 1:
			actions = [&"green-recruit", &"territorial"]
		elif t == 2:
			actions = ["upgrade", "refresh", "freeze"]
		else:
			actions = [&"blackthorn-sapling", &"blackthorn-sapling", &"territorial", "refresh"]
		for step: Variant in actions:
			var action: Dictionary = {"type": step}
			if step is StringName:
				var id: StringName = step
				var index := flow.human().shop_units.find(id)
				action = {"type": "buy", "index": index, "slot": flow.human().board_count()}
			var reason := flow.act(action)
			if reason != "":
				return "Opening changed on turn %d at %s: %s" % [t, step, reason]
		flow.finish_round()
	return ""
