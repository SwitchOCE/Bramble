extends Node
## The glass shows the live keyword, even on a golden Guard with other abilities.
## A spent printed ability keeps its reminder but loses its fangs.

const Posts := preload("res://tools/shop_trial/guard_posts.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Keeps := preload("res://tools/shop_trial/grove_keepsakes.gd")


func _ready() -> void:
	var card := GlassCard.new()
	card.golden = true
	add_child(card)
	Posts.dress_card(card, {"keywords": ["windfury"]}, false)
	assert(not card.has_node("VenomGlass"))
	var unit := {
		"uid": 1,
		"id": "hornet-queen",
		"slot": 0,
		"golden": true,
		"keywords": ["venomous", "taunt", "windfury"]
	}
	var replay := FightReplay.start({}, {"hornet-queen": {"mechanics": ["venomous", "windfury"]}})
	replay.apply({"type": "combat_start", "boards": [[unit], []]})
	var live: Dictionary = replay.boards[0][0]
	var guard := Posts.dress_card(card, live, false)
	assert(guard != null and guard.visible)
	var glass := card.get_node("VenomGlass") as Control
	assert(glass.visible and glass.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	assert(glass.show_behind_parent and glass.get_index() > card.get_node("Face").get_index())
	Posts.dress_card(card, live, false, false)
	assert(not glass.visible)
	Posts.dress_card(card, live, false)
	assert(glass.visible)
	replay.apply({"type": "status", "uid": 1, "status": "venomous", "on": false})
	var spent: Dictionary = replay.boards[0][0]
	assert("venomous" in spent["spent"] and "windfury" in spent["keywords"])
	Posts.dress_card(card, spent, false)
	assert(not glass.visible and guard.visible)
	var content := Trial.content_for(Trial.SHIFT)
	var venom: Dictionary = content.display_table()["venomous"]
	assert(venom["reminder"] == "Destroys the first unit it damages each life.")
	for rule: StringName in [&"thorn_root", &"reborn", &"locust_molt"]:
		for printed: bool in [true, false]:
			_return_check(content, rule, printed, card)
	print("PASS Venomous glass follows Guard, spent charges, Root, Reborn and Spare Shell.")
	get_tree().quit()


## A 1/1 Adder and a unit granted Venomous face two enemies that can each
## kill them. Root restores the recruit. The other returns restore print.
func _return_check(content: GameContent, rule: StringName, printed: bool, card: GlassCard) -> void:
	var game := content.new_session(516)
	Trial.install(game, Trial.SHIFT)
	game.start_round()
	var me := game.player(0)
	var them := game.player(1)
	var id := &"heath-adder" if printed else &"shrew-harrier"
	var fighter := game.new_unit(game.library.get_card(id), false)
	if not printed:
		assert(fighter.grant(game.registry, &"venomous"))
	if rule == &"locust_molt":
		assert(Keeps.grant(game, me, Keeps.SHELL))
		me.place(game.new_unit(game.library.get_card(&"bumblebee"), false), 0)
		me.hand.append(fighter)
		me.hand.append(game.new_unit(game.library.get_card(Trial.ShiftSpells.ID), false))
		assert(game.act(0, {"type": "play", "hand": 1, "target": fighter.uid}).is_empty())
	else:
		me.place(fighter, 0)
		if rule == &"thorn_root":
			assert(fighter.grant_effect(game.registry, rule, {"cost": 1}))
			me.heap(&"thorn_compost").add(&"hedge-knight", 1)
		else:
			assert(fighter.grant(game.registry, rule))
	for slot: int in 2:
		var wall := game.new_unit(game.library.get_card(&"harvest-piper"), false)
		wall.stats.set_attack = 50
		wall.stats.set_health = 50
		them.place(wall, slot)
	var fight := Combat.create(game.geometry, game.config, game.registry, game.library, 1)
	fight.run([me.board, them.board], [0, 1], [me, them], [true, false], [me.hand, them.hand])
	var catalog := {}
	ViewAdapter.add_fight_cards(content, fight.events, catalog)
	var replay := FightReplay.start({}, catalog)
	var glass := card.get_node("VenomGlass") as Control
	var restored := printed or rule == &"thorn_root"
	var triggers: Array[int] = []
	var returned := -1
	for event: Dictionary in fight.events:
		replay.apply(event)
		if event.type == "trigger" and event.mechanic == "venomous":
			triggers.append(event.uid)
		if event.type == "return":
			assert(event.mechanic == rule and event.recruit_uid == fighter.uid)
			assert(triggers == [event.from_uid])
			returned = event.uid
			assert(("venomous" in event.keywords) == restored)
			Posts.dress_card(card, CoreUtil.to_dict(replay.boards[0][0]), false)
			assert(glass.visible == restored)
		if event.type == "status" and event.status == "venomous":
			Posts.dress_card(card, CoreUtil.to_dict(replay.boards[0][0]), false)
			assert(not glass.visible)
	assert(returned >= 0 and triggers.size() == 1 + int(restored))
	assert((returned in triggers) == restored)
