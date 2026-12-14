extends SceneTree
## Compare the shop's "if it died now" with the direct buffs logged by real fights.

const Inheritance := preload("res://tools/shop_trial/inheritance.gd")
const Field := preload("res://tools/shop_trial/field.gd")
const Opening := preload("res://tools/shop_trial/opening.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")

var content := GameContent.load_default()
var flow := GameFlow.new()
var game: GameSession
var player: PlayerState


func _initialize() -> void:
	_start()
	var scout := _put(&"hedgerow-scout", 0)
	scout.stats.perm_attack = 2
	player.slots[0].renown = 4
	_put(&"armsbearer", 4)
	_put(&"harvest-piper", 2)
	_put(&"needle-page", 5)
	game.recruit.refresh_auras(player)
	# F3 and B2 are two steps away. The closer Armsbearer lends 3 but cannot inherit.
	assert(scout.attack() == 12)
	var gift := Inheritance.preview(flow, 0, 0)
	assert(gift == {"attack": 5, "heirs": [2]})
	assert(_actual([0]) == gift)

	_start()
	_put(&"harvest-piper", 0).stats.set_attack = 0
	_put(&"hedgerow-scout", 1)
	_put(&"needle-page", 2).stats.set_attack = 0
	var before := player.view()
	var events := game.events.size()
	gift = Inheritance.preview(flow, 1, 0)
	assert(gift == {"attack": 3, "heirs": [1]})
	assert(before == player.view() and events == game.events.size())
	assert(flow.act({"type": "move", "from": 1, "to": 0}) == "")
	assert(Inheritance.preview(flow, 0, 0) == gift and _actual([0]) == gift)
	gift = Inheritance.preview(flow, 0, 3)
	assert(gift == {"attack": 3, "heirs": [2]})
	assert(flow.act({"type": "move", "from": 0, "to": 3}) == "")
	assert(_actual([3]) == gift)

	_start()
	_put(&"bell-ringer", 0)
	_put(&"needle-sister", 1)
	_put(&"widow-thimble", 2, true)
	_put(&"bell-ringer", 4, true)
	_put(&"grandmother-hob", 5)
	_put(&"old-mother-needle", 6)
	before = player.view()
	gift = Inheritance.preview(flow, 0, 0)
	assert(gift == {"attack": 9, "heirs": [1, 4, 2]})
	assert(before == player.view() and _actual([0]) == gift)

	_start()
	_put(&"hedgerow-scout", 0)
	_put(&"needle-sister", 1)
	_put(&"harvest-piper", 4)
	_put(&"dirge-singer", 6)
	assert(Inheritance.preview(flow, 0, 0) == {"attack": 3, "heirs": [1], "times": 2})
	# Sister dies attacking between the two gifts, so the repeat reaches Piper.
	var recipients: Array[int] = []
	for event: Dictionary in _fight(2).events:
		if event["type"] == "buff" and event["side"] == 0:
			recipients.append(event["slot"])
	assert(recipients == [1, 4])
	_put(&"dirge-singer", 5, true)
	assert(Inheritance.incoming(flow, 4, 1) == {"giver": 0, "attack": 3, "heirs": [1], "times": 3})

	_start()
	var piper := _put(&"harvest-piper", 0)
	_put(&"thimble-sentinel", 1)
	_put(&"needle-page", 6)
	piper.stats.set_attack = 0
	gift = Inheritance.preview(flow, 1, 1)
	assert(gift == {"attack": 3, "heirs": [0]} and _actual([1]) == gift)
	# Now the intended recipient attacks and dies first. The fight has a different heir.
	piper.stats.set_attack = 1
	assert(Inheritance.preview(flow, 1, 1) == gift)
	assert(_actual([0, 1]) == {"attack": 3, "heirs": [6]})

	_start()
	assert(Inheritance.preview(null, 0, 1).is_empty())
	assert(Inheritance.preview(flow, 0, 1).is_empty())
	scout = _put(&"hedgerow-scout", 0)
	_put(&"armsbearer", 4)
	assert(Inheritance.preview(flow, 0, 0).is_empty())
	_put(&"harvest-piper", 1)
	assert(Inheritance.preview(flow, 1, 0).is_empty())
	assert(Inheritance.preview(flow, -1, 0).is_empty())
	assert(Inheritance.preview(flow, 0, 7).is_empty())
	scout.stats.set_attack = 0
	_put(&"bell-ringer", 6)
	game.recruit.refresh_auras(player)
	assert(scout.attack() > 0 and Inheritance.preview(flow, 0, 0).is_empty())

	_start()
	_put(&"hedgerow-scout", 0)
	scout = _put(&"hedgerow-scout", 2)
	for i: int in [3, 4, 5]:
		_put(&"harvest-piper", i)
	# Both Scouts would switch heirs. Only show one if it has a stronger claim.
	assert(Inheritance.incoming(flow, 5, 1).is_empty())
	scout.stats.perm_attack = 1
	assert(Inheritance.incoming(flow, 5, 1) == {"giver": 2, "attack": 4, "heirs": [1]})

	var field := Field.new()
	assert(field.generate(content, Trial.STAMPED, 700) == "")
	assert(_opening(field, Opening.SEEDS[Opening.FORMATION]))
	assert(_opening(field, Opening.REMATCH_SEED))
	print("PASS: Hand-me-down tie, borrowing, swap, modifiers, repeats, death order, both openings")
	quit()


## The same two drags as the trial. Check the prediction against the Scout's own combat buff.
func _opening(field: Field, game_seed: int) -> bool:
	flow = field.match_game(content, Trial.STAMPED, game_seed)
	assert(Opening.prepare(flow, Opening.FORMATION) == "")
	flow.start_round()
	assert(flow.act({"type": "upgrade"}) == "")
	var before := flow.human().view()
	var rematch := game_seed == Opening.REMATCH_SEED
	var source := 4 if rematch else 1
	var destination := 5 if rematch else 2
	var heir := 5 if rematch else 6
	var gift := Inheritance.preview(flow, source, destination)
	if rematch:
		assert(gift.is_empty())
		assert(Inheritance.incoming(flow, 6, 5).is_empty())  # Same Mouse, new slot.
		assert(Inheritance.incoming(flow, 4, 2) == {"giver": 4, "attack": 8, "heirs": [2]})
		gift = Inheritance.incoming(flow, source, destination)
		assert(gift == {"giver": 2, "attack": 8, "heirs": [5]})
	else:
		assert(gift == {"attack": 8, "heirs": [6]})
		# The same slot inherits after swapping Piper and Sister, but the Mouse changes.
		assert(Inheritance.incoming(flow, 6, 4) == {"giver": 1, "attack": 8, "heirs": [4]})
	assert(flow.human().view() == before)
	assert(flow.act({"type": "move", "from": source, "to": destination}) == "")
	var total: int = flow.human().board[heir].attack() + gift["attack"]
	var fight := flow.finish_round()
	var giver := -1
	for event: Dictionary in fight["events"]:
		if event.get("side") != fight["you_side"]:
			continue
		if event["type"] == "trigger" and event["mechanic"] == "mouse_hand_me_down":
			assert(event["slot"] == 2)
			giver = event["uid"]
		elif event["type"] == "buff" and giver >= 0 and event["source_uid"] == giver:
			return event["slot"] == heir and event["attack"] == total
	return false


func _start() -> void:
	game = content.new_session(1)
	flow.session = game
	flow.start_round()
	player = flow.human()
	var wall := game.new_unit(content.library.get_card(&"harvest-piper"), false)
	wall.stats.set_attack = 100
	wall.stats.set_health = 1000
	game.player(1).place(wall, 0)


func _put(id: StringName, slot: int, golden: bool = false) -> Unit:
	var unit := game.new_unit(content.library.get_card(id), golden)
	player.place(unit, slot)
	return unit


func _fight(limit: int) -> Combat:
	game.config.attack_limit = limit
	var fight := Combat.create(game.geometry, game.config, game.registry, game.library, 1)
	var enemy := game.player(1)
	fight.run([player.board, enemy.board], [0, 1], [player, enemy], [false, false])
	return fight


## Every attack in these fixtures kills one friendly unit. Read only the final giver's buffs,
## excluding later gains from other sources. The log reports each recipient's new total.
func _actual(expected_deaths: Array[int]) -> Dictionary:
	var fight := _fight(expected_deaths.size())
	var deaths: Array[int] = []
	var heirs: Array[int] = []
	var giver := -1
	var attack := 0
	for event: Dictionary in fight.events:
		if event["type"] == "death" and event["side"] == 0:
			deaths.append(event["slot"])
			if deaths == expected_deaths:
				giver = event["uid"]
		elif event["type"] == "buff" and giver != -1 and event["source_uid"] == giver:
			var slot: int = event["slot"]
			var gain: int = event["attack"] - player.board[slot].attack()
			if not heirs.is_empty() and gain != attack:
				return {}
			attack = gain
			heirs.append(slot)
	if deaths != expected_deaths or heirs.is_empty():
		return {}
	return {"attack": attack, "heirs": heirs}
