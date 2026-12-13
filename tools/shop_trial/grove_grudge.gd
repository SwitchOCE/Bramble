extends RefCounted
## One comparison for the inspected unit. The other board is unknown. The rows
## describe the rule, not the next fight, and the count is only our current board.

const Badger := preload("res://src/content/badger/lib/badger_rules.gd")
const Pay := preload("res://src/content/badger/mechanics/grudge_pay.gd")
const Glass := preload("res://tools/shop_trial/shift_clarity_glass.gd")
const FURY := "Gain Attack this fight each time this attacks or is attacked."
const GRUDGE := "Gain stats permanently at the start of your next turn, even if this dies."
const COUNT := "Gain more per extra enemy at fight start."
const ROW_H := 28.0


static func prepare(state: Dictionary, player: PlayerState, geometry: BoardGeometry) -> void:
	var board := player.board_units()
	var count := 0
	var keeper := 0
	var times := 1
	for unit: Unit in board:
		var fighter := CombatUnit.from_unit(unit, -1, 0)
		if geometry.is_front(unit.slot) or fighter.query(Mechanic.Q_UNCOUNTED, 0) == 0:
			count += 1
		keeper = maxi(keeper, Pay._biggest(unit, Pay.KEEPER))
		for bound: BoundMechanic in unit.mechanics:
			if bound.id == &"badger_marshal":
				times = bound.mechanic.side_query(
					null, fighter, Badger.Q_FURY_TIMES, times, bound.params
				)
	for unit: Unit in board:
		var card: Dictionary = state["board"][unit.slot]
		card["grove_count"] = count
		card["grove_times"] = times
		if keeper == 0 or not Badger.is_knight(unit.def):
			continue
		# The aura displays the first Keeper, or skips a Knight with printed
		# Grudge. The payment uses the strongest value once, even on a Cub.
		var own := Pay._biggest(unit, Badger.GRUDGE)
		var best := maxi(keeper, own)
		card["amounts"][Badger.GRUDGE] = best
		var grants := Pay._biggest(unit, Pay.KEEPER)
		if grants > 0 and grants < keeper:
			# Its printed offer stays distinct from what your Knights actually get.
			card["text"] = str(card["text"]).replace("have Grudge", "have at least Grudge")
		if keeper > maxi(own, grants):
			var sources: Array = card.get("sources", [])
			sources.append("Grudge %d from your strongest Grudge-keeper." % best)
			card["sources"] = sources


static func panel(terms: Dictionary, card: Dictionary, width: float) -> GlassBox:
	var amounts: Dictionary = card.get("amounts", {})
	var fury: int = amounts.get(Badger.FURY, 0) if terms.has("fury") else 0
	# A Keeper in the shop or hand is itself a Knight, but has no active aura yet.
	var grudge := 0
	if terms.has("grudge"):
		grudge = amounts.get(Badger.GRUDGE, amounts.get(Pay.KEEPER, 0))
	# References such as “Give a unit +1 Fury” describe another card.
	if fury + grudge == 0 or not terms.has("outnumbered"):
		return Glass.panel(terms.values(), width)
	if fury > 0:
		terms["fury"]["words"] = "Fury %d" % fury
		terms["fury"]["reminder"] = FURY
		var times: int = card.get("grove_times", 1)
		if times > 1:
			terms["fury"]["reminder"] += " ×%d while the Marshal stands." % times
			fury *= times
	if grudge > 0:
		terms["grudge"]["words"] = "Grudge %d" % grudge
		terms["grudge"]["reminder"] = GRUDGE
	# Keep the comparison next to its definition, even on a post or with a Reserve.
	var count: Dictionary = terms["outnumbered"]
	terms.erase("outnumbered")
	count["words"] = "Outnumbered"
	count["reminder"] = COUNT if terms.has("squire") else COUNT + " Back-row Squires don’t count."
	if card.has("grove_count"):
		count["reminder"] += "\nYour count now · %d" % card["grove_count"]
	var entries := terms.values()
	entries.append(count)
	var box := Glass.panel(entries, width)
	_compare(box, fury, grudge)
	return box


static func _compare(box: GlassBox, fury: int, grudge: int) -> void:
	var y := box.size.y - Glass.PAD + 5
	var both := fury > 0 and grudge > 0
	var left := box.size.x * (0.22 if both else 0.27)
	var right := box.size.x - left
	var middle := box.size.x * 0.51 if both else right
	GlassUi.title(box, "Short by", left, y, 18, Glass.MINT)
	if fury > 0:
		GlassUi.title(box, "Fury", middle, y, 18, Glass.MINT)
	if grudge > 0:
		GlassUi.title(box, "Grudge", right, y, 18, Glass.MINT)
	for extra: int in 3:
		y += ROW_H
		GlassUi.title(box, str(extra), left, y, 20, Glass.SILVER)
		if fury > 0:
			GlassUi.title(box, "+%d" % (fury * (1 + extra)), middle, y, 20, Glass.LIGHT)
		if grudge > 0:
			var gain := "+%d/+%d" % [grudge * extra, grudge * (1 + extra)]
			GlassUi.title(box, gain, right, y, 20, Glass.LIGHT)
	box.box_size.y = y + ROW_H + Glass.PAD
	box.size = box.box_size
	box.scale = Vector2.ONE * minf(1.0, L1Layout.number("left.hover.h") / box.size.y)
