extends SceneTree
## Run with the editor, --headless --quit-after 1 -s res://tools/shop_trial/shift_cards_check.gd.

const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Inheritance := preload("res://tools/shop_trial/inheritance.gd")
var content := Trial.content_for(Trial.SHIFT)
var game: GameSession
var flow := GameFlow.new()
var player: PlayerState


func _initialize() -> void:
	assert(_cards())
	assert(_gifts())
	assert(_drum(false))
	assert(_drum(true))
	assert(_venom(true))
	assert(_venom(false))
	assert(content.registry.errors.is_empty())
	print("PASS: Second Shift cards, goldens, two gifts, Renown, Charge, Seed and Pile on")
	quit()


func _cards() -> bool:
	var original := Trial.content_for(Trial.STAMPED)
	assert(content.errors.is_empty() and content.library.errors.is_empty())
	var before := original.library.drawable_cards(false)
	var after := content.library.drawable_cards(false)
	assert(before.size() == after.size())
	var changed: Array[StringName] = []
	for i: int in before.size():
		var card := after[i]
		assert(card.id == before[i].id and card.tier == before[i].tier)
		if card.text != before[i].text:
			changed.append(card.id)
	assert(
		(
			changed
			== [
				&"horde-runner",
				&"wheat-raider",
				&"war-drummer",
				&"drill-sergeant",
				&"colour-sergeant",
				&"the-old-hedge",
			]
		)
	)
	var table := content.display_table()
	for golden: bool in [false, true]:
		var runner := ViewAdapter.printed_unit(content, "horde-runner", golden)
		assert(runner.text == "Molt.\nHand-me-down to the nearest Mouse.")
		assert(CardTerms.reminders(runner, table).size() == 2)
		var colours := ViewAdapter.printed_unit(content, "colour-sergeant", golden)
		assert(("6 Renown" if golden else "3 Renown") in colours.text)
		assert("next fight" in " ".join(CardTerms.reminders(colours, table)))
		var drill := ViewAdapter.printed_unit(content, "drill-sergeant", golden)
		assert(drill.text == "Neighbours have Pile on %d." % (2 if golden else 1))
		var drum := ViewAdapter.printed_unit(content, "war-drummer", golden)
		assert("Summons don’t count" in " ".join(CardTerms.reminders(drum, table)))
		assert(CardTerms.pips(drum, table)[0].left == (4 if golden else 2))
	return true


func _start() -> void:
	game = content.new_session(1)
	Trial.install(game, Trial.SHIFT)
	flow.session = game
	flow.content = content
	flow.start_round()
	player = flow.human()
	var wall := game.new_unit(content.library.get_card(&"harvest-piper"), false)
	wall.stats.set_attack = 100
	wall.stats.set_health = 1000
	game.player(1).place(wall, 0)


func _put(id: StringName, slot: int, golden: bool = false) -> Unit:
	var unit := game.new_unit(content.library.get_card(id), golden)
	if slot < 0:
		assert(unit.grant(content.registry, &"pigeon_reserve"))
		player.hand.append(unit)
	else:
		player.place(unit, slot)
	return unit


func _fight() -> Combat:
	game.recruit.refresh_auras(player)
	var fight := Combat.create(game.geometry, game.config, game.registry, game.library, 1)
	var enemy := game.player(1)
	fight.run([player.board, enemy.board], [0, 1], [player, enemy], [true, false], [player.hand])
	assert(fight.result.reason == Combat.REASON_BOARD_EMPTY)
	return fight


## Renown stays out of a Locust's gift. Only a Mouse can receive it.
func _gifts() -> bool:
	_start()
	_put(&"horde-runner", 0)
	_put(&"colour-sergeant", 4)
	_put(&"harvest-piper", 5)
	player.slots[0].renown = 6
	game.recruit.refresh_auras(player)
	assert(Inheritance.preview(flow, 0, 0) == {"attack": 3, "heirs": [5]})
	var fight := _fight()
	var attacks: Array[int] = []
	for event: Dictionary in fight.events:
		if event.type == "buff" and event.side == 0 and event.slot == 5:
			attacks.append(event.attack)
	assert(attacks == [6, 11])
	assert(player.slots[0].renown == 9 and fight.bridge(0).slot(0).renown == 6)
	return true


## Ordinary summons cannot spend Charge or earn Renown. The Runner steps in, returns,
## then dies for good. A golden Drummer still has a charge for a living Seed.
func _drum(golden: bool) -> bool:
	_start()
	_put(&"crab-apple", 0)
	_put(&"colour-sergeant", 4, golden).stats.set_attack = 0
	_put(&"war-drummer", 5, golden).stats.set_attack = 0
	_put(&"harvest-piper", 6).stats.set_health = 1000
	_put(&"horde-runner", -1)
	_put(&"bramble-runner", -1)
	var fight := _fight()
	var left: Array[int] = []
	var seeds: Array[bool] = []
	var gifts: Array[int] = []
	var catalog := {"war-drummer": ViewAdapter.printed_unit(content, "war-drummer", golden)}
	var replay := FightReplay.start({"you_side": 0}, catalog)
	var seed_uid := -1
	var died := false
	for event: Dictionary in fight.events:
		replay.apply(event)
		if event.type == "buff" and event.side == 0 and event.slot == 6:
			gifts.append(event.attack)
		if event.type == "reserve" and event.id == "bramble-runner":
			seed_uid = event.uid
		if event.type == "death" and event.uid == seed_uid:
			died = true
		if event.type == "heap_add" and event.id == "bramble-runner":
			assert(event.source_uid == seed_uid)
			seeds.append(died)
		if event.type == "uses" and event.key == "locust_shift_drum_uses":
			left.append(event.left)
			var drummer: Dictionary = replay.boards[0][5]
			assert(CardTerms.pips(drummer, content.display_table())[0].left == event.left)
	assert(player.slots[0].renown == (18 if golden else 9))
	assert(gifts == [6, 9, 14, 19])
	assert(left == ([3, 2, 1] if golden else [1, 0]))
	assert(seeds == ([false, true] if golden else [true]))
	return true


## The Adder gets a free lethal hit before the first exchange only beside the Mouse.
func _venom(near: bool) -> bool:
	_start()
	_put(&"territorial", 0)
	_put(&"heath-adder", 1)
	_put(&"drill-sergeant", 4 if near else 6)
	var fight := _fight()
	assert(fight.result.winner == 0)
	assert(fight.result.killed[0] == (0 if near else 2))
	var piled := false
	for event: Dictionary in fight.events:
		if event.type == "trigger" and event.mechanic == "mouse_pile_on":
			assert(event.slot == 1)
			piled = true
	return piled == near
