extends Node
## Two namesakes came back. A second life, the other side, a summon and
## a reserve returning cannot substitute for the second starter.

const Glimpse := preload("res://tools/shop_trial/grove_glimpse.gd")


func _ready() -> void:
	var a := {
		"uid": 1,
		"id": "horde-runner",
		"slot": 0,
		"side": 1,
		"attack": 5,
		"health": 3,
		"keywords": []
	}
	var b := a.merged({"uid": 2, "slot": 1}, true)
	var first := {"type": "return", "side": 1, "from_uid": 1, "uid": 3, "slot": 4}
	var second := {"type": "return", "side": 1, "from_uid": 2, "uid": 10, "slot": 0}
	var reserve := {"type": "reserve", "side": 1, "from_hand": true, "slot": 6, "uid": 7}
	var events := [
		{"type": "attack", "side": 1, "uid": 1},
		first,
		first,
		{"type": "return", "side": 1, "from_uid": 3, "uid": 4},
		{"type": "summon", "side": 1, "uid": 5},
		{"type": "return", "side": 1, "from_uid": 5, "uid": 6},
		reserve,
		{"type": "return", "side": 1, "from_uid": 7, "uid": 8},
		{"type": "return", "side": 0, "from_uid": 2, "uid": 9},
	]
	var geometry := BoardGeometry.standard()
	assert(Glimpse._pick([a, b], 1, events, geometry).detail == "No Guards up front.")
	events.append(second)
	var fact := Glimpse._pick([a, b], 1, events, geometry)
	assert(fact.card == a and fact.line == "Led their attack.")
	assert(fact.detail == "2 starters returned.")
	b.keywords = ["taunt"]
	fact = Glimpse._pick([a, b], 1, events, geometry)
	assert(fact.card == b and fact.line == "Only Guard up front.")
	assert(fact.detail == "2 starters returned.")
	var attack := {"type": "attack", "side": 0, "uid": 12, "target_side": 1, "target_uid": 2}
	var hit := {
		"type": "damage", "side": 1, "uid": 2, "source_uid": 12, "amount": 3, "from_attack": true
	}
	var reply := hit.merged({"side": 0, "uid": 12, "source_uid": 2, "amount": 5}, true)
	var exchange := [attack, hit, reply] + events
	assert(Glimpse._pick([a, b], 1, exchange, geometry).detail == "Hit back for 5.")
	events.append(reserve.merged({"slot": 5, "uid": 11}, true))
	assert(Glimpse._pick([a, b], 1, events, geometry).detail == "2 reserves joined in.")
	b.keywords = []
	assert(Glimpse._pick([a, b], 1, events, geometry).detail == "2 reserves joined in.")
	_front_guards()
	print("PASS: distinct returning starters and priority of Guard and reserve evidence.")
	get_tree().quit()


## 183, turn 7. The sturdiest Guard took three attacks, but both came back.
func _front_guards() -> void:
	var geometry := BoardGeometry.standard()
	var a := {"uid": 1, "side": 1, "slot": 0, "health": 15, "attack": 6, "keywords": ["taunt"]}
	var b := a.merged({"uid": 2, "slot": 1}, true)
	var c := a.merged({"uid": 3, "slot": 4}, true)
	var attack := {"type": "attack", "side": 0, "uid": 7, "target_side": 1, "target_uid": 1}
	var hit := {
		"type": "damage", "side": 1, "uid": 1, "source_uid": 7, "amount": 5, "from_attack": true
	}
	var events := [
		attack,
		hit,
		attack,
		hit,
		attack,
		hit,
		{"type": "death", "side": 1, "uid": 1, "slot": 0},
		{"type": "return", "side": 1, "from_uid": 1, "uid": 8},
		{"type": "return", "side": 1, "from_uid": 8, "uid": 9},
		{"type": "return", "side": 0, "from_uid": 2, "uid": 10},
	]
	var board := [a, b, c]
	assert(Glimpse._pick(board, 1, events, geometry).detail == "Took 3 attacks.")
	events.append({"type": "return", "side": 1, "from_uid": 2, "uid": 11})
	b.keywords = []
	assert(Glimpse._pick(board, 1, events, geometry).detail == "Took 3 attacks.")
	b.keywords = ["taunt"]
	assert(Glimpse._pick(board, 1, events, geometry).detail == "Both Guards returned.")
	c.slot = 2
	assert(Glimpse._pick(board, 1, events, geometry).detail == "2 of them returned.")
	var arrival := {"type": "reserve", "from_hand": true, "side": 1, "slot": 0, "uid": 12}
	events.append(arrival)
	events.append(arrival.merged({"uid": 13}, true))
	assert(Glimpse._pick(board, 1, events, geometry).detail == "2 reserves took its place.")
	arrival.slot = 1
	assert(Glimpse._pick(board, 1, events, geometry).detail == "2 reserves joined in.")
