extends "res://src/table/shift_spells.gd".HandCast
## One gesture for a spell on the shelf and in hand. Only a shop drop needs
## to buy first. Hand drops, double-clicks and the older spells keep their input.

signal cast_requested(index: int, target: int)

const Trial := preload("res://src/table/trial_recruit.gd")
const SHARPEN := &"sp_sharpen"
const DESTINATION := {"unit": "a unit on the board", "slot": "an empty slot", "shop": "a shop unit"}
const MARKS := {
	Trial.Market.FirstSpells.BURR_COAT: "Thorns %d" % Trial.Market.FirstSpells.THORNS,
	Trial.Market.FirstSpells.FALLOW: "+%d Renown?" % Trial.Market.FirstSpells.RENOWN,
	Trial.Market.NightMail.ID: "Next turn",
	Trial.Market.HazardPay.ID: "+%d gold?" % Trial.Market.HazardPay.PAYOUT,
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
	var node := _screen.node_for("board" if _kind == "unit" else _kind, slot)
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
	if _spell.def.id != SHARPEN and CoreUtil.to_bool(_game.get("guidance")):
		_explain(label, node, slot)


func _mark(slot: int) -> String:
	if _spell.def.id == SHARPEN:
		var params := _spell.mechanics[0].params
		return "+%d/+%d" % [params.num(&"attack"), params.num(&"health")]
	if _spell.def.id == Trial.Market.FirstSpells.ABOUT_TURN:
		var stats := Trial.Market.FirstSpells.swapped(_game.flow.human().board[slot].stats)
		return "%d/%d" % [stats.attack(), stats.max_health()]
	return MARKS.get(_spell.def.id, _spell.def.name)


## Keep the condition beside the formation, clear of the fighter and the price.
func _explain(label: GlassText, node: Control, slot: int) -> void:
	var card: Dictionary = _press.card
	var detail := card.duplicate()
	if _press.kind == "hand":
		detail.kind_line = "From your hand"
	var notes := PackedStringArray()
	if _spell.def.id == Trial.Market.FirstSpells.ABOUT_TURN:
		notes.append("Borrowed stats and Renown stay put.")
	elif _spell.def.id == Trial.Market.NightMail.ID:
		var unit := _game.flow.session.library.get_card(_game.flow.human().shop_units[slot])
		notes.append("%s leaves the shop now at no extra cost." % unit.name)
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
	if _kind == "shop" and me.shop_units[target] != _screen.state.shop_units[target].id:
		return
	cast_requested.emit(index, target)
