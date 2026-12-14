extends RefCounted
## The full game's shop. Keep Discover and the prepared practice openings independent.

const Barter := preload("res://src/table/barter.gd")
const BarterGlass := preload("res://src/table/shift_spells/barter_glass.gd")
const Leafmould := preload("res://src/table/leafmould.gd")
const LateSpells := preload("res://src/table/late_spells.gd")
const TollGlass := preload("res://src/table/shift_spells/hedge_toll_glass.gd")
const LogGlass := preload("res://src/table/shift_spells/nurse_log_glass.gd")
const ChorusGlass := preload("res://src/table/shift_spells/dawn_chorus_glass.gd")
const NightMail := preload("res://src/table/night_mail.gd")
const FirstSpells := preload("res://src/table/first_spells.gd")
const HazardPay := preload("res://src/table/hazard_pay.gd")
const AboutTurnGlass := preload("res://src/table/shift_spells/about_turn_glass.gd")
const BurrCoatGlass := preload("res://src/table/shift_spells/burr_coat_glass.gd")
const FallowGlass := preload("res://src/table/shift_spells/fallow_glass.gd")
const HazardGlass := preload("res://src/table/shift_spells/hazard_pay_glass.gd")
const MailGlass := preload("res://src/table/shift_spells/night_mail_glass.gd")
const BASE_INCOME_LIMIT := 13
const SHELF_WEIGHTS: Array[int] = [15, 15, 13, 13, 14, 15, 5]


static func install(content: GameContent) -> void:
	NightMail.install(content)
	FirstSpells.install(content)
	HazardPay.install(content)
	LateSpells.install(content)
	Barter.install(content)
	BarterGlass.install(content, Barter.ID)
	Leafmould.install(content)
	TollGlass.install(content, LateSpells.HEDGE_TOLL)
	LogGlass.install(content, LateSpells.NURSE_LOG)
	ChorusGlass.install(content, LateSpells.DAWN_CHORUS)
	AboutTurnGlass.install(content, FirstSpells.ABOUT_TURN)
	BurrCoatGlass.install(content, FirstSpells.BURR_COAT)
	FallowGlass.install(content, FirstSpells.FALLOW)
	HazardGlass.install(content, HazardPay.ID)
	MailGlass.install(content, NightMail.ID)
	var forage := content.library.get_card(&"sp_forage")
	if forage != null:
		forage.cost = 6


## Keep the session's lobby exclusions. Its original unit odds still drive every Discover.
static func configure(game: GameSession) -> ShopOdds:
	game.config.income_fast_until = 11
	var eligible: Array[UnitDef] = []
	for card: UnitDef in game.library.drawable_cards(false):
		if game.unit_odds.weight_of(card.id) > 0:
			eligible.append(card)
	return ShopOdds.create(eligible, SHELF_WEIGHTS, [])


## Exclude both frozen and freshly drawn spells, even when the frozen one is on the right.
## Fall back to a repeat only if the lobby runs out of eligible spells.
static func fill_spells(
	shop: Array[StringName], size: int, odds: ShopOdds, tier: int, rng: Rng
) -> void:
	while shop.size() > size:
		shop.pop_back()
	while shop.size() < size:
		shop.append(PlayerState.NO_CARD)
	for i: int in size:
		if shop[i] != PlayerState.NO_CARD:
			continue
		var id := odds.draw(1, tier, rng, shop)
		shop[i] = odds.draw(1, tier, rng) if id == PlayerState.NO_CARD else id
