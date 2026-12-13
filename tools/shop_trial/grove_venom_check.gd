extends Node
## The glass shows the live keyword, even on a golden Guard with other abilities.
## A spent printed ability keeps its reminder but loses its fangs.

const Posts := preload("res://tools/shop_trial/guard_posts.gd")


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
	print("PASS Venomous glass follows live and spent keywords alongside Guard.")
	get_tree().quit()
