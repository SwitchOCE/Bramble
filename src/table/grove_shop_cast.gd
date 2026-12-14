extends "res://src/table/shift_spells.gd".HandCast
## One gesture for a spell on the shelf and in hand. Only a shop drop needs
## to buy first. Hand drops, double-clicks and the older spells keep their input.

signal cast_requested(index: int, target: int)

const Trial := preload("res://src/table/trial_recruit.gd")
const Late := preload("res://src/table/late_spells.gd")
const SHARPEN := &"sp_sharpen"
const DESTINATION := {"unit": "a unit on the board", "slot": "an empty slot", "shop": "a shop unit"}
const MARKS := {
	Trial.Market.FirstSpells.BURR_COAT: "Thorns %d" % Trial.Market.FirstSpells.THORNS,
	Trial.Market.FirstSpells.FALLOW: "+%d Renown?" % Trial.Market.FirstSpells.RENOWN,
	Trial.Market.NightMail.ID: "Next turn",
	Trial.Market.HazardPay.ID: "+%d gold?" % Trial.Market.HazardPay.PAYOUT,
	Late.HEDGE_TOLL: "Take",
	Late.NURSE_LOG: "Plant",
}

var _game: GameController
var _spell: Unit
var _kind := ""
var _targets: Array[int] = []


func _init(game: GameController) -> void:
	var screen := game.recruit
	super(screen, screen._keeper, screen._board, screen._tips as RecruitTips)
	_game = game


static func destination(card: Dictionary) -> String:
	if not GlassScreen._is_spell(card) or card.id in [Trial.ShiftSpells.ID, Trial.Graft.ID]:
		return ""
	match card.id:
		Trial.Market.Barter.ID:
			return "a starter you bought"
		Late.HEDGE_TOLL:
			return "the middle of three shop units"
		Late.NURSE_LOG:
			return "a slot without a Nurse Log"
		Late.DAWN_CHORUS:
			return "a unit with a death effect"
	return DESTINATION.get(RecruitScreen.target_kind(card), "")


func _pick_up() -> void:
	super()
	_spell = null
	var card: Dictionary = _press.card
	if destination(card).is_empty():
		return
	_kind = RecruitScreen.target_kind(card)
	var index: int = _press.index
	if _press.kind == "hand":
		# The ordinary pickup has already lit this spell's legal targets.
		_spell = _game.flow.human().hand[index]
		_targets = RecruitActions.targets(_screen.state, {"type": "play", "hand": index})
		return
	# As in the card reader, a preview has no session UID.
	var session := _game.flow.session
	var def := session.library.get_card(StringName(str(card.id)))
	_spell = Unit.create(def, -1, false, session.registry, session.config.stat_max)
	_targets.clear()
	var buy := {"type": "buy", "spell": true, "index": index}
	if RecruitActions.allows(_screen.state, buy):
		_targets = _shop_targets()
		_board.light(_kind, _targets)


func _shop_targets() -> Array[int]:
	var rules := _game.flow.session.recruit
	return rules.targets_for(_game.flow.human(), rules.play_target_of(_spell), _spell)


func _preview_drop(at: Vector2) -> void:
	if _spell == null:
		super(at)
		return
	var target := _target_value_at(at, _kind)
	var slot := target if target in _targets else -1
	if slot >= 0 and _kind == "unit":
		var fighter := _game.flow.human().find_uid(target)
		slot = fighter.slot if fighter != null else -1
	if slot == _board._preview_slot:
		return
	_board.clear_drop_preview()
	if slot < 0:
		return
	var zone := "board" if _kind == "unit" else _kind
	if _kind == "slot" and _board.has_unit(slot):
		zone = "board"
	var node := _screen.node_for(zone, slot)
	# The mark follows the target. RecruitBoard clears both on release or focus loss.
	var label := GlassUi.title(node, _mark(slot), node.size.x * 0.5, 8, 32, Color("cdffce"))
	label.z_index = CARRIED_Z + 1
	label.stroke_width = 5
	label.stroke_colour = Color("0b2019")
	while label.size.x > node.size.x - 10 and label.font_px > 16:
		label.font_px -= 1
		label.refresh()
	label.position.x = roundf((node.size.x - label.size.x) * 0.5)
	_board._preview_slot = slot
	_board._drop_preview = label
	if _spell.def.id == Late.HEDGE_TOLL:
		for neighbour: int in [slot - 1, slot + 1]:
			var offer := _screen.node_for("shop", neighbour)
			_nearby(label, node, offer, "Compost", Color("ffd29a"))
	elif _spell.def.id == Late.NURSE_LOG:
		for neighbour: int in _game.flow.session.geometry.neighbours(slot):
			if _board.has_unit(neighbour):
				var ally := _screen.node_for("board", neighbour)
				_nearby(label, node, ally, "+%d Health" % Late.HEALTH, Color("cdffce"))
	if _spell.def.id != SHARPEN and CoreUtil.to_bool(_game.get("guidance")):
		_explain(label, node, slot)


## The main label travels with the target. Keep the other labels on the
## affected cards and let the same drop or cancellation clear them all.
static func _nearby(
	label: GlassText, node: Control, card: Control, words: String, colour: Color
) -> void:
	var center := card.position + Vector2(card.size.x / 2, 8)
	var offset := center - node.position - label.position
	var mark := GlassUi.title(label, words, offset.x, offset.y, 24, colour)
	mark.stroke_width = 5
	mark.stroke_colour = Color("181721")
	mark.refresh()


func _mark(slot: int) -> String:
	if _spell.def.id == Trial.Market.Barter.ID:
		return "Trade for tier %d" % Trial.Market.Barter.reward_tier(_game.flow.human().board[slot])
	if _spell.def.id == Late.DAWN_CHORUS:
		var row := _game.flow.session.geometry.row_of(slot)
		var count := Late.singers(_game.flow.human(), row).size()
		return "1 singer" if count == 1 else "%d singers" % count
	if _spell.def.id == SHARPEN:
		var params := _spell.mechanics[0].params
		return "+%d/+%d" % [params.num(&"attack"), params.num(&"health")]
	if _spell.def.id == Trial.Market.FirstSpells.ABOUT_TURN:
		var stats := Trial.Market.FirstSpells.swapped(_game.flow.human().board[slot].stats)
		return "%d/%d" % [stats.attack(), stats.max_health()]
	return MARKS.get(_spell.def.id, _spell.def.name)


## Releasing a held spell on bare wood lets the player click a target later.
func barter_warning(uid: int) -> String:
	if not is_aiming() or uid not in CoreUtil.to_array(_aim.targets):
		return ""
	var want := CoreUtil.to_dict(_aim.want)
	if want.type != "play":
		return ""
	var me := _game.flow.human()
	var index := CoreUtil.to_int(want.hand)
	if index < 0 or index >= me.hand.size() or me.hand[index].def.id != Trial.Market.Barter.ID:
		return ""
	var starter := me.find_uid(uid)
	return _trade_words(starter) if starter != null else ""


func _trade_words(starter: Unit) -> String:
	var tier := Trial.Market.Barter.reward_tier(starter)
	var words := "Give up %s.\nDiscover a tier %d unit." % [starter.def.name, tier]
	var rules := _game.flow.session.rules as Trial.ShiftRules
	var lost := rules.saving_lost_without(_game.flow.human(), starter)
	if lost > 0:
		words += "\nYour level discount drops by %d gold." % lost
	return words


## Keep the condition beside the formation, clear of the fighter and the price.
func _explain(label: GlassText, node: Control, slot: int) -> void:
	var card: Dictionary = _press.card
	var detail := card.duplicate()
	if _press.kind == "hand":
		detail.kind_line = "From your hand"
	var notes := PackedStringArray()
	if _spell.def.id == Trial.Market.Barter.ID:
		detail.text = _trade_words(_game.flow.human().board[slot])
	elif _spell.def.id == Trial.Market.FirstSpells.ABOUT_TURN:
		notes.append("Borrowed stats and Renown stay put.")
	elif _spell.def.id == Trial.Market.NightMail.ID:
		var unit := _game.flow.session.library.get_card(_game.flow.human().shop_units[slot])
		notes.append("%s leaves the shop now at no extra cost." % unit.name)
	elif _spell.def.id == Late.HEDGE_TOLL:
		var me := _game.flow.human()
		var offers: Array = _screen.state.shop_units
		detail.text = (
			"Take %s. Put %s and %s in your Compost."
			% [
				CoreUtil.to_dict(offers[slot]).get("name", "this unit"),
				CoreUtil.to_dict(offers[slot - 1]).get("name", "the unit on the left"),
				CoreUtil.to_dict(offers[slot + 1]).get("name", "the unit on the right")
			]
		)
		var trail: Dictionary = Trial.economy(_game.flow.session, me).get("trail", {})
		if not trail.is_empty() and absi(CoreUtil.to_int(trail.slot) - slot) <= 1:
			notes.append("This ends the Trade Route.")
	elif _spell.def.id == Late.DAWN_CHORUS:
		var geometry := _game.flow.session.geometry
		var where := "front" if geometry.is_front(slot) else "back"
		notes.append("The bells stay on the %s row even if you move the singers." % where)
	elif _spell.def.id == Late.NURSE_LOG:
		notes.append("The log stays here even if you move the fighter.")
	var pane := GlassParts.tip_text(detail, true, notes, _screen._display_table())
	var edge := _screen.slot_xy(GlassScreen.FRONT_SLOTS - 1).x + _screen.card_box().x
	var x := (edge + L1Layout.middle().end.x) * 0.5
	var y := (_screen.geom("shopBot") + _screen.geom("sill")) * 0.5
	pane.position = (Vector2(x, y) - pane.size * 0.5 - node.position - label.position).round()
	pane.z_as_relative = false
	pane.z_index = CARRIED_Z - 1
	label.add_child(pane)


func _drop(pressed: Dictionary, at: Vector2) -> void:
	if pressed.kind != "spell" or _spell == null or at.y >= _screen.geom("sill"):
		super(pressed, at)
		return
	# Recheck both ends before spending. A valid target with an illegal buy
	# still reaches the normal refusal, so the player learns why it failed.
	var index: int = pressed.index
	var me := _game.flow.human()
	if index >= me.shop_spells.size() or me.shop_spells[index] != _spell.def.id:
		return
	var target := _target_value_at(at, _kind)
	if target < 0 or target not in _shop_targets():
		return
	if _kind == "shop":
		var reach := 1 if _spell.def.id == Late.HEDGE_TOLL else 0
		for i: int in range(target - reach, target + reach + 1):
			var seen := CoreUtil.to_dict(_screen.state.shop_units[i])
			if seen.get("id") != me.shop_units[i]:
				return
	cast_requested.emit(index, target)
