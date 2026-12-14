extends Control
## Pins in the wood, one per marked place. The quiet bells stay behind
## even if every singer leaves. Only the current singers ring.

const Late := preload("res://src/table/late_spells.gd")
const PANE := """
<svg xmlns="http://www.w3.org/2000/svg" width="144" height="144" viewBox="0 0 100 100">
<defs>
 <linearGradient id="brass" x2="1" y2=".1">
  <stop stop-color="#d06425"/><stop offset=".39" stop-color="#fffca6"/>
  <stop offset=".7" stop-color="#ffba30"/><stop offset="1" stop-color="#b14a22"/>
 </linearGradient>
 <linearGradient id="leaf" x2=".2" y2="1">
  <stop stop-color="#feffa0"/><stop offset=".5" stop-color="#b7f843"/>
  <stop offset="1" stop-color="#36b366"/>
 </linearGradient>
</defs>
<g stroke="#121825" stroke-width="6" stroke-linejoin="round" stroke-linecap="round">
%s
</g>
</svg>
"""
const SPROUT := """
<path fill="#63382c" d="M11 68L70 54Q98 52 94 79L33 95Z"/>
<path fill="#91c643" d="M6 71Q7 53 25 58L45 53 69 47Q88 41 95 60L62 63 37 76Z"/>
<path fill="#ffd277" d="M8 77Q8 60 25 61Q42 62 42 79Q40 95 25 95Q8 94 8 77Z"/>
<path fill="#9a422e" stroke-width="4" d="M19 78Q18 68 28 72Q37 79 28 85Q20 87 19 78Z"/>
<path fill="#84de4b" d="M45 65L41 33 55 28 57 63Z"/>
<path fill="url(#leaf)" d="M49 48Q6 55 5 12Q43 8 49 48ZM49 44Q49 3 94 4Q96 47 49 44Z"/>
<path fill="#2e9951" stroke-width="4" d="M49 48Q6 55 5 12ZM49 44L94 4Q96 47 49 44Z"/>
"""
const BELL := """
<circle cx="50" cy="20" r="11" fill="#ab592a"/>
<circle cx="50" cy="78" r="11" fill="#ff9c27"/>
<path fill="url(#brass)" d="M17 76L25 61 29 43C34 18 66 18 71 43L75 61 83 76Z"/>
<path fill="#ffe584" stroke-width="5" d="M16 76L25 61H75L84 76Z"/>
<path fill="#fffbc0" stroke="none" d="M37 55Q35 38 49 34L45 55Z"/>
"""
const RINGING := """
<path fill="#fff6ba" stroke-width="5" d="M4 20L10 13 25 34 5 30ZM78 13L92 4 96 17 75 31Z"/>
<g transform="rotate(-17 50 50)">%s</g>
"""

# A card is 140 × 250. Leave room for Worked at the shoulder, a neighbouring
# Guard post at y=104, abilities at 155 and the two stat discs below them.
const BELL_BOX := Rect2(116, 54, 36, 36)
const LOG_BOX := Rect2(119, 120, 34, 34)
# The next fighter’s live medals reach six pixels into the 12 px fight gap.
const FIGHT_INSET := Vector2(9, 0)
const QUIET := Color("c59974")
static var _glass: Dictionary[String, Texture2D] = {}

var _game: GameController
var _screen: RecruitScreen
var _shown := -1
var _lifted := -1


func _init(game: GameController) -> void:
	name = "LateSpellGlass"
	_game = game
	_screen = game.recruit
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	z_index = RecruitBoard.SLOT_PILL_Z


func _process(_delta: float) -> void:
	if not _screen.is_visible_in_tree():
		return
	var input := _screen._input
	var held := -1
	if input._carry != null and input._press.get("kind") == "board":
		held = CoreUtil.to_int(input._press["index"])
	if held != _lifted or _shown != _screen.shown_count():
		_shown = _screen.shown_count()
		_lifted = held
		queue_redraw()


func _draw() -> void:
	var slots: Array = _screen.state.get("slots", [])
	var board: Array = _screen.state.get("board", [])
	var singers: Array[int] = []
	var checked := false
	for i: int in slots.size():
		var slot: Dictionary = slots[i]
		for mark: Dictionary in slot.get("keywords", []):
			if mark["id"] == Late.LOG_MARK:
				_pin(i, LOG_BOX, SPROUT)
			elif mark["id"] == Late.CHORUS_MARK:
				if not checked:
					var row := _game.flow.session.geometry.row_of(i)
					singers = Late.singers(_game.flow.human(), row)
					checked = true
				var card := CoreUtil.to_dict(board[i])
				var rings := i != _lifted and CoreUtil.to_int(card.get("uid", -1)) in singers
				if rings:
					_pin(i, BELL_BOX, RINGING % BELL)
				else:
					_pin(i, BELL_BOX, BELL, QUIET)


func _pin(slot: int, box: Rect2, svg: String, tint: Color = Color.WHITE) -> void:
	var texture := _texture(svg)
	if texture != null:
		var at := _screen.slot_xy(slot) + box.position
		draw_texture_rect(texture, Rect2(at, box.size), false, tint)


## Live combat, starting boards and replay use the recorded slots on both sides.
## A quiet bell remembers the cast. A new occupant can't sing it again.
static func dress_fight(screen: FightScreen) -> void:
	var content := screen._tips.content
	if content == null or not content.library.has(Late.NURSE_LOG):
		return
	var slots: Array = screen.state.get("slots", [])
	for side: int in 2:
		var row: Array = slots[side] if side < slots.size() else []
		for i: int in GlassScreen.BOARD_SLOTS:
			var entry := CoreUtil.to_dict(row[i]) if i < row.size() else {}
			var log_here := false
			var chorus := false
			for mark: Dictionary in entry.get("keywords", []):
				log_here = log_here or mark["id"] == Late.LOG_MARK
				chorus = chorus or mark["id"] == Late.CHORUS_MARK
			var slot := screen._slots.get_node("Slot_%d_%d" % [side, i])
			_fight_pin(slot, "NurseLog", log_here, LOG_BOX, SPROUT)
			_fight_pin(slot, "DawnChorus", chorus, BELL_BOX, BELL, QUIET)


## SlotLayer reuses the same backing when only hidden keywords changed.
static func _fight_pin(
	slot: Node, key: String, on: bool, box: Rect2, svg: String, tint: Color = Color.WHITE
) -> void:
	var pin := slot.get_node_or_null(key) as TextureRect
	if pin != null:
		pin.visible = on
	elif on:
		pin = TextureRect.new()
		pin.name = key
		pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pin.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		pin.texture = _texture(svg)
		pin.self_modulate = tint
		pin.position = box.position - FIGHT_INSET
		pin.size = box.size
		pin.z_index = RecruitBoard.SLOT_PILL_Z
		slot.add_child(pin)


static func _texture(svg: String) -> Texture2D:
	if not _glass.has(svg):
		var image := Image.new()
		if image.load_svg_from_string(PANE % svg) != OK:
			push_error("Could not draw the slot glass.")
			return null
		image.generate_mipmaps()
		_glass[svg] = ImageTexture.create_from_image(image)
	return _glass[svg]
