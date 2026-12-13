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
	print("PASS: distinct returning starters and priority of Guard and reserve evidence.")
	get_tree().quit()
