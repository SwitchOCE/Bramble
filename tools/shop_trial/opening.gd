extends RefCounted
## Fixed starts are played from seed with normal opponents, commands and gold.
## Stop just before GameController starts the requested turn.

const FORMATION := 5
const RELIEF := 7
const SEEDS := {2: 4, 4: 322, FORMATION: 985, RELIEF: 985}
const REMATCH_SEED := 37337
const POST := 2
const FORMATION_SLOTS := {
	&"hedgerow-scout": 1,
	&"harvest-piper": 4,
	&"needle-sister": 6,
	&"grenadier-guard": 3,
	&"fencing-master": 5,
	&"colour-sergeant": 1,
	&"armsbearer": 4,
	&"needle-page": 1,
	&"hedge-layer": 0,
}
const FORMATION_TURNS := [
	[&"hedgerow-scout"],
	["upgrade"],
	[&"harvest-piper"],
	["upgrade", "refresh", &"needle-sister", &"grenadier-guard", "post"],
]


static func prepare(flow: GameFlow, turn: int) -> String:
	var rematch := flow.game_seed == REMATCH_SEED
	for t: int in range(1, turn):
		if flow.is_over() or not flow.human_alive():
			return "Opening ended before turn %d." % t
		flow.start_round()
		var actions: Array = []
		# Bury twice and sell the Hedge Layer to pay for the turn 5 level.
		if turn == RELIEF and t == 3:
			actions = [&"harvest-piper", &"hedge-layer", "bury"]
		elif turn == RELIEF and t == 4:
			actions = ["bury", "sell"] + FORMATION_TURNS[3]
		elif turn == RELIEF and t == 5:
			actions = ["upgrade", "move"]
		elif turn == RELIEF and t == 6:
			actions = (
				[&"armsbearer", &"needle-page"]
				if rematch
				else [&"fencing-master", &"colour-sergeant"]
			)
		elif turn in [FORMATION, RELIEF]:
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
				if turn in [FORMATION, RELIEF]:
					slot = FORMATION_SLOTS[id]
					if id == &"hedgerow-scout" and rematch:
						slot = POST
				action = {"type": "buy", "index": index, "slot": slot}
			elif step == "bury":
				var hedge := flow.human().board[FORMATION_SLOTS[&"hedge-layer"]]
				action = {
					"type": "ability",
					"uid": hedge.uid,
					"mechanic": "thorn_bury_gold",
					"target": 1 if t == 3 else 0
				}
			elif step == "sell":
				action = {"type": "sell", "slot": FORMATION_SLOTS[&"hedge-layer"]}
			elif step == "move":
				var source := 4 if rematch else 1
				action = {"type": "move", "from": source, "to": source + 1}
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
