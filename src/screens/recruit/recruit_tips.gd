class_name RecruitTips
extends GlassTips
## Read the selected card on the left and the following offer on the right.
## Both windows leave every shop and formation slot in view.

const PORTRAIT_HEIGHT := 250.0
const CUE_HEIGHT := 112.0
const RIM := Color("ceaa6c")

const PREVIEW_FIELDS: PackedStringArray = [
	"golden", "attack", "health", "base_attack", "base_health", "max_health"
]

## The hand card standing up while hovered, and where it rests: Vector3(x, y, turn in radians).
var standing: Control
var rest: Vector3 = Vector3.ZERO
## The card a click just put back: its detail shows while it settles.
var put_back: Control

var _hot_rest_z: int
var _standing_rest_z: int
var _recruit: RecruitScreen
var _keywords: Control
var _preview_node: GlassCard
var _original: Dictionary = {}
var _original_marks: Array[KeywordMark] = []


func _init(screen: GlassScreen) -> void:
	super(screen)
	fixed_keywords = true
	# Wrap reminders to the column at their usual font sizes.
	keyword_width = window_rect().size.x
	_recruit = screen as RecruitScreen
	screen.tree_exiting.connect(_reset_golden)


func make_tip() -> void:
	super()
	if is_instance_valid(_keywords) and _keywords.get_parent() == _screen._front:
		return
	_keywords = Control.new()
	_keywords.name = "KeywordReminders"
	_keywords.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_keywords.position = L1Layout.point("left.hover")
	_keywords.z_index = tip.z_index
	_screen._front.add_child(_keywords)


func _keyword_parent() -> Control:
	return _keywords


## The owner's choice: "Golden in place" for a hand card and a Discover option.
func _show_golden(target: Dictionary, at: Vector2) -> void:
	if str(target["kind"]) not in ["hand", "discover"]:
		super(target, at)
		return
	show(target, at)
	if hot != target["node"] or not tip.visible:
		return
	var node: GlassCard = target["node"]
	if _preview_node == node:
		return
	_preview_node = node
	for key: String in PREVIEW_FIELDS:
		_original[key] = node.get(key)
	for child: Node in node.get_children():
		if child is KeywordMark:
			_original_marks.append(child)
			node.remove_child(child)
	var card: Dictionary = target["card"]
	var golden: GlassCard = _screen._unit_card(card, node.card_height)
	for key: String in PREVIEW_FIELDS:
		node.set(key, golden.get(key))
	for child: Node in golden.get_children():
		golden.remove_child(child)
		node.add_child(child)
	node.set_numbers(golden.attack, golden.health)
	golden.free()


func _reset_golden() -> void:
	if is_instance_valid(_preview_node):
		for key: String in PREVIEW_FIELDS:
			_preview_node.set(key, _original[key])
		for child: Node in _preview_node.get_children():
			if child is KeywordMark:
				_preview_node.remove_child(child)
				child.queue_free()
		for mark: KeywordMark in _original_marks:
			_preview_node.add_child(mark)
		_preview_node.set_numbers(_preview_node.attack, _preview_node.health)
	else:
		for mark: KeywordMark in _original_marks:
			mark.queue_free()
	_preview_node = null
	_original.clear()
	_original_marks.clear()


func _pause_preview() -> void:
	if _preview_node != null:
		hide()


func hover(here: Vector2) -> void:
	if _recruit._waiting.hover(here, self):
		return
	var drop: int = GlassPieces.as_int(_recruit.state.get("tier_up_drop", 0))
	var target: Dictionary = _recruit.target_at(here, false)
	if drop > 0 and target.get("id", "") == "tier" and not _recruit.is_discovering():
		var button: Control = target["node"]
		_show_discount(button, drop)
	else:
		super(here)


func _show_discount(button: Control, drop: int) -> void:
	if hot != button or not tip.visible:
		clear()
		var pane: GlassBox = GlassBox.new()
		pane.name = "TierUpDrop"
		pane.use_css("stage", "#tip .txt")
		var words: GlassText = GlassText.from_rule("stage", "#tip .n", "−%d next turn" % drop)
		words.name = "Value"
		words.colour = GlassPieces.rule_colour("stage", "#tip .txt", "color")
		words.refresh()
		var pad: Array = GlassPieces.rule("stage", "#tip .txt", "padding")
		words.position = Vector2(GlassPieces.as_float(pad[1]), GlassPieces.as_float(pad[0]))
		words.position += Vector2.ONE * pane.border_width
		pane.box_size = words.size + words.position * 2.0
		pane.refresh()
		pane.add_child(words)
		tip.add_child(pane)
		tip.position = popup_position(pane, true)
	set_hot(button)
	tip.show()


func fade() -> void:
	_recruit._waiting.close()
	_drop_details()
	super()


func show(target: Dictionary, at: Vector2) -> void:
	if target["kind"] == "waiting_pile":
		_recruit._waiting.hover(at, self)
		return
	var node: Control = target.get("node")
	if node != null and node != put_back and _recruit._keeper.is_busy(node):
		# no detail on a card still on its way (just dropped, say) until it is still
		hide()
		return
	if str(target["kind"]) == "player":
		_show_player(target)
		return
	if str(target["kind"]) == "discover":
		_show_discover(target)
		return
	if str(target["kind"]) in ["ability", "ability_off"]:
		_show_ability(target)
		return
	super(target, at)


## Leave room beneath the name for the last known formation.
func _show_player(target: Dictionary) -> void:
	var node: Control = target["node"]
	if hot != node or not tip.visible:
		clear()
		var player: Dictionary = target["card"]
		var box: GlassBox = GlassBox.new()
		box.use_css("stage", "#tip .txt")
		var label: GlassText = GlassText.from_rule("stage", "#tip .n", str(player.get("name", "")))
		label.colour = GlassPieces.rule_colour("stage", "#tip .txt", "color")
		label.refresh()
		var pad: Array = GlassPieces.rule("stage", "#tip .txt", "padding")
		label.position = (
			Vector2(GlassPieces.as_float(pad[1]), GlassPieces.as_float(pad[0]))
			+ Vector2.ONE * box.border_width
		)
		box.box_size = label.size + 2.0 * label.position
		box.refresh()
		box.add_child(label)
		tip.add_child(box)
		var area := window_rect()
		tip.position = Vector2(area.get_center().x - box.size.x * 0.5, area.position.y).round()
	set_hot(node)
	tip.show()


func set_hot(node: Control) -> void:
	var previous: Control = hot
	if node != hot:
		_reset_golden()
		_hot_rest_z = node.z_index if is_instance_valid(node) else 0
	super(node)
	if previous != node:
		light_tier(previous, false)
		light_tier(node, true)
	# Discover's choices belong above its veil even after the shared hover resets their z.
	for option: Control in [previous, node]:
		if is_instance_valid(option) and option.name.begins_with("Discover_"):
			option.z_index = RecruitDiscover.Z + 1
	if node != standing:
		set_down()


## The tier on hover (buy-screen-l1.md §11 item 15, owner L3): a board or hand card pointed at
## gets its tier's light hugging it, the same light as a shop card's halo (S1). Nothing is drawn
## on the card itself.
func light_tier(node: Control, on: bool) -> void:
	if not is_instance_valid(node):
		return
	var old: Node = node.get_node_or_null("TierLight")
	if old != null:
		node.remove_child(old)
		old.queue_free()
	if not on:
		return
	var card: Dictionary = {}
	for target: Dictionary in _recruit._targets:
		if target.get("node") == node and str(target["kind"]) in ["board", "hand"]:
			card = target.get("card", {})
			break
	var face: Control = node.get_node_or_null("Face")
	if card.is_empty() or face == null or not card.has("tier"):
		return
	var light: L1Light = tier_hug(node, GlassPieces.as_int(card["tier"]))
	node.add_child(light)
	node.move_child(light, face.get_index())


## The tier's light hugging a card or hand spell, behind its face (not yet added to it).
static func tier_hug(node: Control, tier: int) -> L1Light:
	var face: Control = node.get_node("Face")
	var tint: Color = L1Layout.shop_tint(tier)
	var circle: bool = node is GlassSpell
	var light: L1Light = L1Light.make(
		L1Light.Shape.CIRCLE if circle else L1Light.Shape.CARD,
		Rect2(Vector2.ZERO, node.size),
		Color(tint, 1.0),
		"TierLight"
	)
	light.show_behind_parent = face.show_behind_parent
	light.glow(
		Vector3(
			L1Layout.number("light.hover.grow"),
			L1Layout.number("light.hover.blur"),
			L1Layout.number("light.hover.share") * tint.a
		)
	)
	light.blend(L1Layout.number("light.shop.additive")).dim_over_backdrop()
	return light


## A hovered hand card stands up, unturned, at the L1 height for its kind.
func stand(node: Control) -> void:
	if standing == node:
		return
	set_down()
	# a card still landing (a click puts a pressed card back) is at its place first
	_recruit._keeper.finish(node)
	standing = node
	_standing_rest_z = _hot_rest_z if node == hot else node.z_index
	rest = Vector3(node.position.x, node.position.y, node.rotation)
	node.rotation = 0.0
	node.z_index = int(L1Layout.number("hand.hover_z"))
	_set_raised(true)
	node.position.y = L1Layout.number(
		"hand.spell_hover_y" if node is GlassSpell else "hand.unit_hover_y"
	)


## The standing hand card back to its rest.
func set_down() -> void:
	if is_instance_valid(standing):
		standing.position = Vector2(rest.x, rest.y)
		standing.rotation = rest.z
	_release_standing()


## The standing hand card is no longer this detail's (a press carries it from where it stands).
func forget_standing() -> void:
	_reset_golden()
	_release_standing()


func _release_standing() -> void:
	if is_instance_valid(standing):
		standing.z_index = _standing_rest_z
		_set_raised(false)
	standing = null


func _set_raised(on: bool) -> void:
	if standing is GlassCard:
		(standing as GlassCard).set_raised(on)
	elif standing is GlassSpell:
		(standing as GlassSpell).set_raised(on)


static func window_rect(right := false) -> Rect2:
	var area := L1Layout.rect("left.hover")
	if right:
		area.position.x = L1Layout.stage_size().x - area.end.x
	return area


static func popup_position(pane: Control, right := false) -> Vector2:
	var area := window_rect(right)
	var fit := minf(1.0, minf(area.size.x / pane.size.x, area.size.y / pane.size.y))
	pane.scale = Vector2.ONE * fit
	return area.get_center() - pane.size * fit * 0.5


func _detail_height() -> float:
	return PORTRAIT_HEIGHT


## One dark pane behind the portrait and its rules. The same inlay frames the
## next offer. The original words and keyword controls keep their hit areas.
static func frame(dimensions: Vector2, rim := RIM) -> GlassBox:
	var panel := GlassBox.new()
	panel.name = "Inspection"
	panel.box_size = dimensions
	panel.layers = [{"kind": "radial", "at": [30, 0], "stops": [["#254248", 0], ["#0c1d22", 100]]}]
	panel.radii = Vector4.ONE * 18
	panel.border_width = 2
	panel.border_colour = rim
	panel.shadows = [
		{"inset": false, "x": 0, "y": 8, "blur": 20, "spread": 0, "colour": "#000000a0"}
	]
	panel.refresh()
	return panel


static func arrange_card(card: Control, words: GlassBox, area: Rect2) -> void:
	# The rules sit directly on the dark inlay. Keep the existing typesetting.
	words.layers = []
	words.shadows = []
	words.border_colour = Color.TRANSPARENT
	words.refresh()
	var title := words.get_child(0) as GlassText
	while title.size.x > words.size.x - title.position.x * 2.0 and title.font_px > 18:
		title.font_px -= 1
		title.refresh()
	var fit := minf(1.0, (area.size.y - 16.0) / words.size.y)
	words.scale = Vector2.ONE * fit
	var width := area.size.x - words.size.x * fit
	card.position = (
		area.position + Vector2((width - card.size.x) * 0.5, (area.size.y - card.size.y) * 0.5)
	)
	words.position = area.position + Vector2(width, (area.size.y - words.size.y * fit) * 0.5)


func _layout_details(target: Dictionary) -> void:
	var area := window_rect()
	var words := tip.get_node_or_null("Words") as GlassBox
	var card := tip.get_node_or_null("Card") as Control
	var kind := str(target["kind"])
	if kind == "hand" and not _recruit.is_aiming() and words != null:
		var selected: Control = target["node"]
		stand(selected)
	if kind == "discover":
		# The option already has a portrait. Keep the repeated rules on that
		# option and the reminder stack clear of the first option's text.
		for option: Dictionary in _recruit.targets_of("discover"):
			var node: Control = option.node
			var edge := node.position.x + (node.size.x - KeywordStyle.PANE_W) * 0.5
			area.size.x = minf(area.size.x, edge - area.position.x - KeywordStyle.GAP)
	elif words != null:
		tip.position = area.position
		# Retain room for terms under an offer even with exceptionally long rules.
		var height := minf(310.0, maxf(PORTRAIT_HEIGHT, words.size.y) + 24.0)
		var primary := Rect2(Vector2.ZERO, Vector2(area.size.x, height))
		if card != null:
			var panel := tip.get_node_or_null("Inspection") as GlassBox
			if panel == null:
				panel = frame(primary.size)
				tip.add_child(panel)
				tip.move_child(panel, 0)
				arrange_card(card, words, primary)
		else:
			primary.size.y = words.size.y
			words.position = Vector2((area.size.x - words.size.x) * 0.5, 0.0)
		area.position.y += primary.size.y + KeywordStyle.GAP
		area.size.y -= primary.size.y + KeywordStyle.GAP
	if details.is_empty():
		return
	var total := -KeywordStyle.GAP
	for box: GlassBox in details:
		total += box.size.y + KeywordStyle.GAP
	# A long glossary can take the opposite window unless that slot has a
	# following offer. Keep the foot of that window free for the board cue.
	var savings: Dictionary = _recruit.state.get("shift_savings", {})
	var offer: Dictionary = savings.get("trail", {})
	var follows: bool = kind == "shop" and offer.get("slot", -1) == target.get("index", -2)
	if total > area.size.y and words != null and kind != "discover" and not follows:
		area = window_rect(true)
		if _screen._stage.has_node("GroveLinks"):
			area = area.grow_side(SIDE_BOTTOM, -CUE_HEIGHT)
	var fit := minf(1.0, minf(area.size.x / keyword_width, area.size.y / total))
	var at := area.position - _keywords.position
	at.x += (area.size.x - keyword_width * fit) * 0.5
	for box: GlassBox in details:
		box.position = at
		box.scale = Vector2.ONE * fit
		at.y += (box.size.y + KeywordStyle.GAP) * fit


func show_words(target: Dictionary, at: Vector2) -> void:
	super(target, at)
	tip.position = popup_position(last_box())


## An ability has words alone, with the same glossary as a card.
func _show_ability(target: Dictionary) -> void:
	var node: Control = target["node"]
	if hot != node or _icon_mark != null or not tip.visible:
		clear()
		var words: Dictionary = target["card"]
		tip.add_child(
			GlassParts.tip_text(words, false, PackedStringArray(), _screen._display_table())
		)
	tip.visible = true
	open_details(target)
	set_hot(node)


## A Discover option is drawn big already: its hover is the words alone, with every reminder (no
## enlarged copy over it), over the option's own text pane, which it repeats and adds to: the
## other options stay clear.
func _show_discover(target: Dictionary) -> void:
	var node: Control = target["node"]
	if hot != node or _icon_mark != null or not tip.visible:
		clear()
		var card: Dictionary = target["card"]
		var text: GlassBox = GlassParts.tip_text(
			card, GlassScreen._is_spell(card), _recruit._reminders(card), _recruit._display_table()
		)
		tip.add_child(text)
	# over the option's own text pane, which it repeats and adds to: the other options stay clear
	var box: GlassBox = last_box()
	tip.position = Vector2(
		node.position.x + node.size.x / 2.0 - box.box_size.x / 2.0,
		node.position.y + node.size.y + RecruitDiscover.TEXT_DOWN
	)
	tip.visible = true
	open_details(target)
	set_hot(node)
