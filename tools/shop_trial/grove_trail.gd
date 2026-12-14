extends "res://tools/shop_trial/shift_rules.gd"
## A fresh opening card can lead to one named purchase above the opening shop tier.
## Keep the promise in this variant's recorded state, independent of the formation.

var _offers: Dictionary[int, Dictionary] = {}


static func enabled() -> bool:
	return OS.get_cmdline_user_args().has("--trail")


func open_shop(game: GameSession, player: PlayerState, kept: Array[StringName]) -> void:
	if player.tier not in [3, 4, 5]:
		return
	var fresh: Array[int] = []
	for slot: int in player.shop_units.size():
		if slot < kept.size() and kept[slot] != PlayerState.NO_CARD:
			continue
		if player.shop_units[slot] != PlayerState.NO_CARD:
			fresh.append(slot)
	# First eligible slot in a uniform permutation. A card with more potential
	# followers gets no extra chances. Neither draw touches the ordinary shop.
	var rng := Rng.derive(game.seed_value, "trail:%d:%d" % [player.id, game.round_number])
	rng.shuffle(fresh)
	for slot: int in fresh:
		var lead := game.library.get_card(player.shop_units[slot])
		var options := _followers(game, lead, player.tier + 1)
		if not options.is_empty():
			_offers[player.id] = {
				"slot": slot, "lead": lead.id, "follower": options[rng.index(options.size())]
			}
			return


static func _followers(game: GameSession, lead: UnitDef, tier: int) -> Array[UnitDef]:
	var options: Array[UnitDef] = []
	if lead.tribes.is_empty() or "All" in lead.tribes:
		return options
	for card: UnitDef in game.library.drawable_cards(false):
		if card.tier != tier or card.tribes.is_empty() or game.unit_odds.weight_of(card.id) <= 0:
			continue
		if not Array(lead.tribes).any(card.has_tribe):
			options.append(card)
	return options


func state(player: PlayerState) -> Dictionary:
	var savings := super(player)
	savings["trail_mode"] = true
	if _offers.has(player.id):
		var offer := _offers[player.id]
		var follower: UnitDef = offer["follower"]
		savings["trail"] = {
			"slot": offer["slot"],
			"id": follower.id,
			"name": follower.name,
			"tier": follower.tier,
			"price": unit_price(player, follower),
		}
	return savings


## Recruit has charged the buyer and emptied this slot. Only a paid unit
## purchase reaches it, before any gain, targeting or triple can interfere.
func on_purchase(player: PlayerState, slot: int, id: StringName) -> void:
	if slot < 0 or not _offers.has(player.id):
		return
	var offer := _offers[player.id]
	if slot == offer["slot"] and id == offer["lead"]:
		var follower: UnitDef = offer["follower"]
		player.shop_units[slot] = follower.id
		expire(player)


func discard_taken(player: PlayerState) -> void:
	if _offers.has(player.id):
		var offer := _offers[player.id]
		if player.shop_units[offer["slot"]] != offer["lead"]:
			expire(player)


func expire(player: PlayerState) -> void:
	_offers.erase(player.id)


func finish(player: PlayerState) -> void:
	expire(player)  # Freeze keeps the actual cards only.
	super(player)
