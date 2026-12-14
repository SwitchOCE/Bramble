extends "res://src/table/shift_spells.gd".HandCast
## Sharpen can go straight from the shop to a fighter. The hand, double-clicks
## and spells with other targets keep their normal purchase and casting gestures.

signal cast_requested(index: int, target: int)

const SHARPEN := &"sp_sharpen"

var _flow: GameFlow
var _targets: Array[int] = []
var _bonus := ""


func _init(game: GameController) -> void:
	var screen := game.recruit
	super(screen, screen._keeper, screen._board, screen._tips as RecruitTips)
	_flow = game.flow


func _pick_up() -> void:
	super()
	_targets.clear()
	_bonus = ""
	if _press.kind != "spell" or _press.card.id != SHARPEN:
		return
	# As in the card reader, a preview has no session UID.
	var session := _flow.session
	var def := session.library.get_card(SHARPEN)
	var spell := Unit.create(def, -1, false, session.registry, session.config.stat_max)
	var kind := session.recruit.play_target_of(spell)
	_targets = session.recruit.targets_for(_flow.human(), kind, spell)
	var buy := {"type": "buy", "spell": true, "index": _press.index}
	if RecruitActions.allows(_screen.state, buy):
		_board.light("unit", _targets)
		var params := spell.mechanics[0].params
		_bonus = "+%d/+%d" % [params.num(&"attack"), params.num(&"health")]


func _preview_drop(at: Vector2) -> void:
	if _bonus.is_empty():
		super(at)
		return
	var hit := _screen.card_target_at(at, ["board"])
	var slot := CoreUtil.to_int(hit.get("index", -1))
	if slot == _board._preview_slot:
		return
	_board.clear_drop_preview()
	if slot < 0 or hit.card.uid not in _targets:
		return
	# RecruitBoard clears this on release, cancellation or a new state.
	var node: Control = hit.node
	var label := GlassUi.title(node, _bonus, node.size.x * 0.5, 8, 32, Color("cdffce"))
	label.z_index = CARRIED_Z + 1
	label.stroke_width = 5
	label.stroke_colour = Color("0b2019")
	label.refresh()
	_board._preview_slot = slot
	_board._drop_preview = label


func _drop(pressed: Dictionary, at: Vector2) -> void:
	if pressed.kind != "spell" or pressed.card.id != SHARPEN or at.y >= _screen.geom("sill"):
		super(pressed, at)
		return
	var target := _target_value_at(at, "unit")
	if target in _targets:
		cast_requested.emit(CoreUtil.to_int(pressed.index), target)
