extends RefCounted
## Fixed starts are played from seed with normal opponents, commands and gold.
## Stop just before GameController starts the requested turn.

const FORMATION := 5
const SEEDS := {2: 4, 4: 322, FORMATION: 985}
const REMATCH_SEED := 37337
const POST := 2
const FORMATION_SLOTS := {
	&"hedgerow-scout": 1, &"harvest-piper": 4, &"needle-sister": 6, &"grenadier-guard": 3
}
const FORMATION_TURNS := [
	[&"hedgerow-scout"],
	["upgrade"],
	[&"harvest-piper"],
	["upgrade", "refresh", &"needle-sister", &"grenadier-guard", "post"],
]


static func prepare(flow: GameFlow, turn: int) -> String:
	for t: int in range(1, turn):
		flow.start_round()
		var actions: Array = []
		if turn == FORMATION:
			actions = FORMATION_TURNS[t - 1]
		elif turn == 2:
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
				var slot := flow.human().board_count()
				if turn == FORMATION:
					slot = FORMATION_SLOTS[id]
					if id == &"hedgerow-scout" and flow.game_seed == REMATCH_SEED:
						slot = POST
				action = {"type": "buy", "index": index, "slot": slot}
			elif step == "post":
				var guard := flow.human().board[FORMATION_SLOTS[&"grenadier-guard"]]
				action = {
					"type": "ability",
					"uid": guard.uid,
					"mechanic": "pigeon_grenadier",
					"target": POST
				}
			var reason := flow.act(action)
			if reason != "":
				return "Opening changed on turn %d at %s: %s" % [t, step, reason]
		flow.finish_round()
	return ""
