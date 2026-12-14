extends Control
## A pair of ivory panes holds a single drop while Venomous is live.
## The printed keyword and its hover target keep their place below the face.

const LEAD := Color("101922")
const LIGHT := Color("fffae3")
const IVORY := Color("e3f0e7")
const SHADE := Color("92afb5")
const DARK := Color("124a3c")
const MOSS := Color("47951c")
const ACID := Color("bcf429")
const GLEAM := Color("edff82")


static func dress(card: GlassCard, data: Dictionary, enabled: bool) -> void:
	var live: bool = (
		"venomous" in data.get("keywords", []) and "venomous" not in data.get("spent", [])
	)
	_show(card, enabled and live)


## Hover detail gets the same glass, including when Alt previews a golden.
static func hover(tips: GlassTips) -> void:
	if not is_instance_valid(tips.hot) or not tips.hot is GlassCard or not tips.tip.visible:
		return
	var source := tips.hot.get_node_or_null("VenomGlass") as Control
	if source != null:
		var face := tips.tip.get_node_or_null("Card") as GlassCard
		if face != null:
			_show(face, source.visible)


static func _show(card: GlassCard, live: bool) -> void:
	var glass: Control = card.get_node_or_null("VenomGlass")
	if live and glass == null:
		glass = new()
		glass.name = "VenomGlass"
		glass.mouse_filter = MOUSE_FILTER_IGNORE
		glass.scale = card.size / L1CardFace.draw_size()
		# Leave Renown, attack and health above the inlay during a lunge.
		glass.show_behind_parent = true
		card.add_child(glass)
		card.move_child(glass, card.get_node("Face").get_index() + 1)
	if glass != null:
		glass.visible = live


func _draw() -> void:
	_fang()
	draw_set_transform(Vector2(140, 0), 0, Vector2(-1, 1))
	_fang()
	draw_set_transform(Vector2.ZERO, 0)
	_drop()


func _fang() -> void:
	var root := Vector2(25, 28)
	var top := Vector2(54, 15)
	var inside := Vector2(46, 36)
	var tip := Vector2(48, 55)
	var outside := Vector2(33, 43)
	draw_colored_polygon(
		PackedVector2Array([Vector2(14, 34), Vector2(70, 7), Vector2(70, 25)]), LEAD
	)
	draw_polygon(
		PackedVector2Array([Vector2(19, 32), Vector2(70, 9), Vector2(70, 19)]),
		PackedColorArray([DARK, MOSS, DARK])
	)
	var tooth := PackedVector2Array([root, top, inside, tip, outside])
	draw_polygon(tooth, PackedColorArray([LIGHT, LIGHT, IVORY, SHADE, IVORY]))
	draw_colored_polygon(PackedVector2Array([top, inside, tip, Vector2(38, 31)]), SHADE)
	tooth.append(root)
	draw_polyline(tooth, LEAD, 3.8, true)
	draw_line(Vector2(27, 27), Vector2(50, 17), LIGHT, 1.5, true)


func _drop() -> void:
	var path := PackedVector2Array(
		[
			Vector2(70, 13),
			Vector2(80, 27),
			Vector2(83, 35),
			Vector2(82, 42),
			Vector2(76, 48),
			Vector2(66, 49),
			Vector2(59, 44),
			Vector2(56, 36),
			Vector2(59, 29),
		]
	)
	draw_colored_polygon(path, ACID)
	draw_colored_polygon(
		PackedVector2Array([path[0], path[1], path[2], path[3], path[4], path[5], Vector2(74, 37)]),
		MOSS
	)
	draw_colored_polygon(
		PackedVector2Array([path[8], Vector2(72, 25), Vector2(66, 42), path[6], path[7]]), GLEAM
	)
	path.append(path[0])
	draw_polyline(path, LEAD, 4.5, true)
	draw_polyline(
		PackedVector2Array([Vector2(63, 36), Vector2(64, 32), Vector2(68, 27)]), LIGHT, 3.4, true
	)
	draw_line(Vector2(66, 45), Vector2(74, 44), GLEAM, 1.7, true)
