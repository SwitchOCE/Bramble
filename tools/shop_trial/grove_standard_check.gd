extends SceneTree
## Constructed fights using the trial library, regular purchases and combat runner.
## Run headlessly with -s res://tools/shop_trial/grove_standard_check.gd.

const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Keeps := preload("res://tools/shop_trial/grove_keepsakes.gd")
const ID := Keeps.STANDARD
const BALLISTA := &"toothpick-ballista"
const RESERVE := &"territorial"

var content := Trial.content_for(Trial.SHIFT)
var game: GameSession
var me: PlayerState
var rival: PlayerState


func _initialize() -> void:
	quit(1)
	assert(_fork())
	assert(_recorded())
	assert(_zero_and_equal())
	assert(_returns())
	assert(_batch())
	assert(_summon())
	assert(_marshal())
	assert(_gifts())
	assert(_copies())
	assert(_later_gains())
	assert(_limit())
	assert(content.registry.errors.is_empty())
	print("PASS: Last Standard, purchase fork, snapshots, arrivals, returns, layers and gifts")
	quit(0)


func _start(enabled: bool = true) -> void:
	game = content.new_session(1)
	Trial.install(game, Trial.SHIFT)
	game.start_round()
	me = game.player(0)
	rival = game.player(1)
	me.tier = 5
	if enabled:
		assert(Keeps.grant(game, me, ID))


func _put(player: PlayerState, card: StringName, slot: int) -> Unit:
	var unit := game.new_unit(game.library.get_card(card), false)
	if slot < 0:
		player.hand.append(unit)
	else:
		player.place(unit, slot)
	return unit


func _wall() -> void:
	var wall := _put(rival, &"harvest-piper", 0)
	wall.stats.set_attack = 100
	wall.stats.set_health = 1000


func _fight(fight_seed: int = 1) -> Combat:
	game.recruit.refresh_auras(me)
	game.recruit.refresh_auras(rival)
	var fight := Combat.create(game.geometry, game.config, game.registry, game.library, fight_seed)
	fight.run([me.board, rival.board], [0, 1], [me, rival], [true, false], [me.hand, rival.hand])
	return fight


func _events(fight: Combat, kind: String, side: int = 0) -> Array[Dictionary]:
	var matches: Array[Dictionary] = []
	for event: Dictionary in fight.events:
		if event.type == kind and event.get("side", -1) == side:
			matches.append(event)
	return matches


## Check the replay contract as well as the numbers. A marked death need never pay.
func _loans(fight: Combat, side: int = 0) -> Array[Dictionary]:
	var loans: Array[Dictionary] = []
	var triggers := 0
	var marked: Dictionary = {}
	for event: Dictionary in fight.events:
		if event.get("side", -1) != side:
			continue
		if event.type == "death" and event.has("standard_attack"):
			assert(marked.is_empty() and event == _events(fight, "death", side)[0])
			marked = event
		if event.get("mechanic", "") != ID:
			continue
		if event.type == "trigger":
			assert(event.uid == -1 and triggers == 0)
			triggers += 1
		if event.type == "stats":
			assert(triggers == 1 and event.source_uid == marked.uid and event.slot == marked.slot)
			assert(event.standard_attack == marked.standard_attack and not event.permanent)
			assert(event.attack == event.standard_attack + event.renown + event.aura_attack)
			loans.append(event)
	assert(loans.size() == triggers)
	return loans


## The same two gold buy the same card. Either order draws without the Keepsake.
func _fork() -> bool:
	for enabled: bool in [false, true]:
		for swap: bool in [false, true]:
			for fight_seed: int in range(1, 11):
				_start(enabled)
				_put(me, BALLISTA, 0)
				_put(me, &"bumblebee", 1)
				_put(rival, &"widow-thimble", 0)
				me.gold = 2
				me.shop_units[0] = RESERVE
				assert(game.act(0, {"type": "buy", "index": 0}) == "" and me.gold == 0)
				if swap:
					assert(game.act(0, {"type": "move", "from": 0, "to": 1}) == "")
				var fight := _fight(fight_seed)
				assert(fight.result.reason == Combat.REASON_BOARD_EMPTY)
				var winner := 1 if swap else 0
				assert(fight.result.winner == (winner if enabled else -1))
				var loans := _loans(fight)
				assert(loans.size() == int(enabled) and me.counter(Keeps.TOTAL) == int(enabled))
				if enabled:
					var loan := loans[0]
					assert(loan.uid == _events(fight, "reserve")[0].uid)
					assert(loan.previous_attack == 5 and loan.attack == (2 if swap else 8))
					assert(me.hand[0].stats.own_attack() == 5)
				else:
					assert(not _events(fight, "death")[0].has("standard_attack"))
	return true


## Both sides have a Standard, one restored with shifted UIDs from a saved fight.
func _recorded() -> bool:
	_start()
	_put(me, &"fencing-master", 0)
	_put(me, RESERVE, -1)
	var saved: Dictionary = RecordState.fight_players(game)[0]
	FightSnapshot.restore_player(saved, rival, game, GhostRun.UID_STRIDE)
	var before: Dictionary = RecordState.fight_players(game)[1]
	for n: int in [1, 2]:
		var fight := _fight()
		var replay := FightReplay.start({"you_side": 0}, {})
		for event: Dictionary in fight.events:
			replay.apply(event)
			if event.type == "stats" and event.get("mechanic") == ID:
				var shown: Dictionary = replay.boards[event.side][event.slot]
				assert(shown.uid == event.uid and shown.attack == 10)
				assert(not shown.has("fight_gains"))
		for side: int in 2:
			var loan := _loans(fight, side)[0]
			assert(loan.attack == 10 and loan.own_attack == 5)
		assert(me.counter(Keeps.TOTAL) == n and rival.counter(Keeps.TOTAL) == 0)
		assert(RecordState.fight_players(game)[1] == before)
	return true


## Even a loan that makes no change, or prevents attacking, spends the one mark.
func _zero_and_equal() -> bool:
	for amount: int in [0, 5]:
		_start()
		_wall()
		_put(me, &"harvest-piper", 0).stats.set_attack = amount
		_put(me, RESERVE, -1)
		_put(me, RESERVE, -1)
		var fight := _fight()
		var calls := _events(fight, "reserve")
		var loan := _loans(fight)[0]
		assert(loan.uid == calls[0].uid and loan.attack == amount and calls[1].attack == 5)
		assert(Keeps.progress(me) == "1 unit borrowed Attack")
	return true


func _returns() -> bool:
	_start()
	_wall()
	_put(me, &"wheat-raider", 0).stats.perm_attack = 6
	_put(me, &"the-old-hedge", 4)
	var no_heir := _fight()
	assert(_events(no_heir, "return").size() == 2 and _loans(no_heir).is_empty())
	assert(_events(no_heir, "death")[0].standard_attack == 10 and me.counter(Keeps.TOTAL) == 0)
	_start()
	_wall()
	_put(me, &"husk-sentry", 0).stats.perm_attack = 6
	var twin := _put(me, &"husk-sentry", -1)
	assert(twin.grant(game.registry, &"pigeon_reserve"))
	_put(me, RESERVE, -1)
	var fight := _fight()
	var returns := _events(fight, "return")
	var loan := _loans(fight)[0]
	assert(returns.size() == 2 and returns[0].attack == 5 and returns[1].attack == 5)
	assert(loan.recruit_uid == twin.uid and loan.attack == 9 and twin.stats.own_attack() == 5)
	assert(returns[1].from_uid == loan.uid and _events(fight, "reserve").size() == 2)
	return true


func _cleave() -> void:
	_put(rival, &"flying-ace", 0)
	_put(rival, &"old-brock", 1)
	_put(rival, &"old-brock", 2)


## Cleave empties both slots. The first reservist prefers the second slot's Renown.
func _batch() -> bool:
	for second: bool in [false, true]:
		_start()
		_cleave()
		_put(me, &"needle-page", 0)
		_put(me, &"bumblebee", 1)
		me.slots[1].renown = 1
		_put(me, RESERVE, -1)
		if second:
			_put(me, RESERVE, -1)
		var fight := _fight()
		var called := _events(fight, "reserve")
		assert(called[0].slot == 1 and called[0].attack == 6)
		var loans := _loans(fight)
		assert(loans.size() == int(second))
		if second:
			assert(loans[0].uid == called[1].uid and loans[0].attack == 4)
	# A different unit's return can claim it when a Hopper took the returner's own slot.
	_start()
	_cleave()
	_put(me, &"needle-page", 2)
	var recruit := _put(me, &"green-recruit", 3)
	assert(recruit.grant(game.registry, &"reborn"))
	var crowded := _fight()
	var back := _events(crowded, "return")[0]
	var loan := _loans(crowded)[0]
	assert(back.slot == 2 and loan.uid == back.uid and loan.attack == 4)
	return true


func _summon() -> bool:
	_start()
	_wall()
	_put(me, &"old-stump", 0)
	_put(me, RESERVE, -1)
	me.slots[0].renown = 2
	me.heap(&"thorn_compost").add(&"hedge-knight", 1)
	var fight := _fight()
	var loan := _loans(fight)[0]
	assert(loan.uid == _events(fight, "summon")[0].uid and loan.attack == 5)
	assert(loan.renown == 0 and _events(fight, "reserve")[0].attack == 7)
	# The Knight still gains Fury on top of the loan.
	for event: Dictionary in _events(fight, "damage", 1):
		if event.source_uid == loan.uid:
			return event.amount == 6
	return false


## A Private gets the slot's Renown. An Air Marshal must use the new Attack immediately.
func _marshal() -> bool:
	_start()
	_wall()
	_put(me, BALLISTA, 0)
	_put(me, &"recruiting-sergeant", 4)
	_put(me, &"air-marshal", 6)
	me.slots[0].renown = 2
	var fight := _fight()
	var loan := _loans(fight)[0]
	assert(loan.id == "private" and loan.own_attack == 2 and loan.renown == 2)
	var attack := _events(fight, "attack")[1]
	assert(attack.uid == loan.uid and attack.out_of_turn)
	for event: Dictionary in _events(fight, "damage", 1):
		if event.source_uid == loan.uid:
			return event.amount == loan.attack
	return false


func _gifts() -> bool:
	_start()
	_put(me, &"fencing-master", 0)
	var mother := _put(me, &"old-mother-needle", 4)
	var widow := _put(me, &"widow-thimble", 5)
	for slot: int in 3:
		_put(rival, &"old-brock", slot)
	me.gold = 4
	me.shop_units[0] = &"hedgerow-scout"
	me.shop_spells[0] = &"second-shift"
	assert(game.act(0, {"type": "buy", "index": 0}) == "")
	assert(game.act(0, {"type": "buy", "spell": true, "index": 0}) == "")
	assert(game.act(0, {"type": "play", "hand": 1, "target": me.hand[0].uid}) == "")
	assert(me.gold == 0)
	var loan := _loans(_fight())[0]
	assert(loan.own_attack == 3 and loan.attack == 10 and me.hand[0].stats.own_attack() == 3)
	assert(mother.stats.own_attack() == 10 and widow.stats.own_attack() == 8)
	return true


## War-drummer calls the Scout's gift before the usual arrival listeners.
## Later King Speck's Cousin copies 3, even though the Scout fought with 8.
func _copies() -> bool:
	_start()
	_wall()
	_put(me, BALLISTA, 0)
	_put(me, &"king-speck", 4)
	_put(me, &"war-drummer", 5)
	var scout := _put(me, &"hedgerow-scout", -1)
	assert(scout.grant(game.registry, &"pigeon_reserve"))
	var fight := _fight()
	var loan := _loans(fight)[0]
	assert(loan.attack == 8 and loan.own_attack == 3)
	for event: Dictionary in _events(fight, "trigger"):
		if event.mechanic == "locust_shift_drum":
			assert(fight.events.find(loan) < fight.events.find(event))
			var cousin := _events(fight, "summon")[0]
			return cousin.id == "cousin" and cousin.attack == 3
	return false


func _later_gains() -> bool:
	_start()
	_wall()
	_put(me, BALLISTA, 0)
	_put(me, &"armsbearer", 4)
	_put(me, &"the-colonel", 5)
	var recruit := _put(me, RESERVE, -1)
	me.slots[0].renown = 2
	var fight := _fight()
	var loan := _loans(fight)[0]
	assert(loan.standard_attack == 8 and loan.aura_attack == 3 and loan.renown == 4)
	assert(loan.attack == 15 and recruit.stats.own_attack() == 5)
	var block := Keeps.Standard.Borrowed.new(recruit.stats, 8)
	block.combat_attack += 2
	assert(block.attack() == 10 and block.own_attack() == 7)
	block.aura_attack = 4
	block.renown = 1
	assert(block.attack() == 15 and block.own_attack() == 7)
	block.stat_max = 12
	assert(block.attack() == 12 and block.duplicate_block().own_attack() == 7)
	return true


func _limit() -> bool:
	_start()
	_wall()
	_put(me, BALLISTA, 0)
	_put(me, RESERVE, -1)
	game.config.combat_trigger_limit = 1
	var fight := _fight()
	assert(fight.result.reason == Combat.REASON_TRIGGER_LIMIT)
	assert(_loans(fight).is_empty() and me.counter(Keeps.TOTAL) == 0)
	return true
