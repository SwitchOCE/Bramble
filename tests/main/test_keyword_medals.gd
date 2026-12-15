extends GutTest
## The picture changes with the fight. The printed rule and its hover target stay put.

const Posts := preload("res://src/table/guard_posts.gd")
const Medals := preload("res://src/table/keyword_medals.gd")


func test_discover_offers_show_the_same_threats_as_the_shop() -> void:
	var screen := RecruitScreen.new()
	autofree(screen)
	var posts := Posts.new(screen)
	autofree(posts)
	var adder := GlassCard.new()
	var spell := Control.new()
	add_child_autofree(adder)
	add_child_autofree(spell)
	var data := {"keywords": ["venomous"]}
	screen._targets = [
		{"kind": "discover", "index": 0, "node": adder, "card": data},
		{"kind": "discover", "index": 1, "node": spell, "card": {}},
	]
	posts._fighters()
	assert_true((adder.get_node("VenomGlass") as Control).visible)
	assert_eq(spell.get_child_count(), 0)


func test_a_spent_charge_leaves_room_for_the_other_live_abilities() -> void:
	var card := GlassCard.new()
	card.golden = true
	add_child_autofree(card)
	var live := {"keywords": ["taunt", "cleave", "venomous", "windfury", "badger_overrun"]}
	var shield := Posts.dress_card(card, live, true)
	assert_true(shield.visible)
	var bottom := shield.position.y + shield.size.y * shield.scale.y
	for key: String in ["VenomGlass", "TwiceGlass", "CleaveGlass", "OverrunGlass"]:
		var pin := card.get_node(key) as TextureRect
		assert_true(pin.visible)
		assert_not_null(pin.texture)
		assert_eq(pin.mouse_filter, Control.MOUSE_FILTER_IGNORE)
		assert_true(pin.show_behind_parent)
		assert_gt(pin.get_index(), card.get_node("Face").get_index())
		assert_gt(pin.position.y, bottom)
		bottom = pin.get_rect().end.y
	assert_lte(bottom, 142.0)
	var twice := card.get_node("TwiceGlass") as Control
	var crowded := twice.position.y
	live["spent"] = ["venomous"]
	Posts.dress_card(card, live, true)
	assert_false((card.get_node("VenomGlass") as Control).visible)
	assert_true(twice.visible and shield.visible)
	assert_lt(twice.position.y, crowded)
	Posts.dress_card(card, live, true, false)
	assert_false(twice.visible)
	Posts.dress_card(card, {"keywords": ["venomous"]}, true)
	assert_true((card.get_node("VenomGlass") as Control).visible)
	assert_false(twice.visible)


func test_a_reused_hover_follows_the_fighter_even_when_the_next_has_no_medals() -> void:
	var screen := GlassScreen.new()
	autofree(screen)
	var tips := GlassTips.new(screen)
	tips.tip = Control.new()
	add_child_autofree(tips.tip)
	var face := GlassCard.new()
	face.card_height = 375.0
	face.name = "Card"
	tips.tip.add_child(face)
	var flier := GlassCard.new()
	add_child_autofree(flier)
	Medals.dress(flier, {"keywords": ["cleave"]}, true)
	tips.hot = flier
	Medals.hover(tips)
	var badge := face.get_node("CleaveGlass") as Control
	assert_true(badge.visible)
	var magnification := face.card_height / flier.card_height
	var original := flier.get_node("CleaveGlass") as Control
	assert_almost_eq(badge.size.y, original.size.y * magnification, 0.1)
	tips.hot = GlassCard.new()
	add_child_autofree(tips.hot)
	Medals.hover(tips)
	assert_false(badge.visible)


func test_a_medal_opens_the_printed_reminder_only_while_live() -> void:
	var screen := GlassScreen.new()
	autofree(screen)
	var tips := GlassTips.new(screen)
	var card := GlassCard.new()
	add_child_autofree(card)
	screen._stage = card
	var mark := KeywordMark.make({"id": "venomous", "name": "Venomous", "reminder": "Test"}, true)
	mark.position = Vector2(80, 200)
	card.add_child(mark)
	var data := {"keywords": ["venomous"]}
	Medals.dress(card, data, true)
	var at := mark.emblem.get_rect().get_center()
	assert_same(tips._border_at(card, at), mark)
	data["spent"] = ["venomous"]
	Medals.dress(card, data, true)
	assert_null(tips._border_at(card, at))
	assert_same(tips._border_at(card, mark.get_rect().get_center()), mark)


func test_the_guard_shield_opens_its_reminder_on_a_hand_card() -> void:
	var screen := GlassScreen.new()
	autofree(screen)
	var tips := GlassTips.new(screen)
	var card := GlassCard.new()
	card.card_height = 162.0
	add_child_autofree(card)
	screen._stage = card
	var mark := KeywordMark.make({"id": "taunt", "name": "Guard", "reminder": "Test"}, true)
	mark.position = Vector2(73, 56)
	card.add_child(mark)
	var shield := Posts.dress_card(card, {"keywords": ["taunt"]}, false)
	var centre := shield.position + shield.size * shield.scale * 0.5
	assert_true(Geometry2D.is_point_in_polygon(centre, L1CardFace.unit_outline(card.size)))
	assert_same(tips._border_at(card, centre), mark)
