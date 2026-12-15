class_name L1ColumnArt
extends RefCounted
## Painted plates, roundels and text shared by the L1 recruit HUD.

const CREAM: Color = Color("fbf3dc")
const PLATE_INK: Color = Color("efe6d0")
const BOOK: String = (
	'<path d="M12 6.5C9.5 4.8 6.5 4.5 3.5 5v13c3-.5 6-.2 8.5 1.5'
	+ ' 2.5-1.7 5.5-2 8.5-1.5V5c-3-.5-6-.2-8.5 1.5zM12 6.5v13"/>'
)
const HISTORY: String = '<path d="M4.5 12a7.5 7.5 0 1 0 2.4-5.5M4 4.5v4h4M12 8v4.2l2.8 1.8"/>'
const COG: String = (
	'<circle cx="12" cy="12" r="3.2"/>'
	+ '<path d="M12 2.5v3M12 18.5v3M2.5 12h3M18.5 12h3M5.3 5.3l2.1 2.1'
	+ 'M16.6 16.6l2.1 2.1M5.3 18.7l2.1-2.1M16.6 7.4l2.1-2.1"/>'
)


static func area(rect: Rect2) -> Control:
	var node: Control = Control.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = rect.position
	node.size = rect.size
	return node


static func picture(texture: Texture2D, rect: Rect2) -> TextureRect:
	var node: TextureRect = TextureRect.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.position = rect.position
	node.size = rect.size
	node.texture = texture
	return node


static func piece(file: String, rect: Rect2) -> TextureRect:
	var node: TextureRect = picture(GlassPieces.texture("l1/" + file + ".png"), rect)
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if file in ["l1p-roundel-slate", "l1p-coin", "l1h-heart", "l1p-plate"]:
		var mounting := area(Rect2(Vector2.ZERO, rect.size))
		mounting.show_behind_parent = true
		mounting.draw.connect(_draw_mounting.bind(mounting, node.texture, file))
		node.add_child(mounting)
	return node


## Cast the silhouette of each fitting onto the window. Only the roundels get
## a brass bezel. The heart and the money keep their original outlines.
static func _draw_mounting(mounting: Control, texture: Texture2D, file: String) -> void:
	var rect := Rect2(Vector2.ZERO, mounting.size)
	if file == "l1h-heart":
		rect.size.y = rect.size.x / texture.get_size().aspect()
		rect.position.y = (mounting.size.y - rect.size.y) / 2.0
	rect.position.y += minf(4.0, rect.size.y * 0.065)
	mounting.draw_texture_rect(texture, rect.grow(2), false, Color("00000070"))
	mounting.draw_texture_rect(texture, rect, false, Color("000000ac"))
	if file == "l1p-roundel-slate":
		var centre := mounting.size * 0.5
		var radius := centre.x
		mounting.draw_circle(centre, radius + 2, Color("100e0d"), true, -1, true)
		mounting.draw_circle(centre, radius + 0.6, Color("745137"), true, -1, true)
		mounting.draw_arc(centre, radius, 3.1, 5.6, 32, Color("c49864"), 1.5, true)


static func text(words: String, px: float, ink: Color) -> GlassText:
	var label: GlassText = GlassText.new()
	label.words = words
	label.weight = 700
	label.font_px = px
	label.colour = ink
	return label.refresh()


static func fit_number(
	label: GlassText, words: String, px: float, center: Vector2, room: float
) -> void:
	label.words = words
	label.font_px = px
	var width: float = label.line_size().x
	# STAND-IN: long numbers keep their whole value by using a smaller font.
	if width > room:
		label.font_px = maxf(1.0, floorf(px * room / width))
	label.refresh()
	label.position = center - label.size / 2.0


static func shadow(y: float, blur: float, colour: String) -> Dictionary:
	return {"x": 0.0, "y": y, "blur": blur, "colour": colour, "spread": 0.0, "inset": false}


static func gradient(
	colours: PackedColorArray, stops: PackedFloat32Array, from: Vector2, to: Vector2
) -> GradientTexture2D:
	var ramp: Gradient = Gradient.new()
	ramp.colors = colours
	ramp.offsets = stops
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = ramp
	texture.fill_from = from
	texture.fill_to = to
	return texture


static func icon_texture(markup: String, tint: Color, px: int, stroke: float) -> Texture2D:
	return GlassPieces.svg_icon('<svg viewBox="0 0 24 24">' + markup + "</svg>", tint, px, stroke)


static func icon(markup: String, tint: Color, px: int, stroke: float) -> TextureRect:
	return picture(icon_texture(markup, tint, px, stroke), Rect2(Vector2.ZERO, Vector2.ONE * px))


static func roundel(key: String, markup: String) -> TextureRect:
	var rect: Rect2 = L1Layout.rect(key)
	var face: TextureRect = piece("l1p-roundel-slate", rect)
	var mark: TextureRect = icon(
		markup, CREAM, int(L1Layout.number(key + ".icon")), L1Layout.number(key + ".stroke")
	)
	mark.name = "Icon"
	mark.position = (face.size - mark.size) / 2.0
	face.add_child(mark)
	return face


static func set_roundel_hover(face: TextureRect, key: String, markup: String, hot: bool) -> void:
	var mark: TextureRect = face.get_node("Icon")
	mark.texture = icon_texture(
		markup, GlassUi.GO if hot else CREAM, int(mark.size.x), L1Layout.number(key + ".stroke")
	)


## An icon entry with the same release-to-open behaviour as GlassUi.button.
static func entry(key: String, markup: String, open: Callable) -> TextureRect:
	var face: TextureRect = roundel(key, markup)
	face.mouse_filter = Control.MOUSE_FILTER_STOP
	face.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	face.mouse_entered.connect(func() -> void: set_roundel_hover(face, key, markup, true))
	face.mouse_exited.connect(func() -> void: set_roundel_hover(face, key, markup, false))
	face.gui_input.connect(
		func(event: InputEvent) -> void:
			var click: InputEventMouseButton = event as InputEventMouseButton
			if click != null and click.button_index == MOUSE_BUTTON_LEFT and not click.pressed:
				open.call()
	)
	return face


## Short, bevelled strips for the turn, hand count and economy readouts.
static func plaque(rect: Rect2, tint: Color = Color("27444c")) -> Control:
	var plate := area(rect)
	plate.draw.connect(_draw_plaque.bind(plate, tint))
	return plate


static func _draw_plaque(plate: Control, tint: Color) -> void:
	var w := plate.size.x
	var h := plate.size.y
	var cut := minf(h * 0.45, w * 0.23)
	var edge := PackedVector2Array(
		[
			Vector2(0, h / 2),
			Vector2(cut, 0),
			Vector2(w - cut, 0),
			Vector2(w, h / 2),
			Vector2(w - cut, h),
			Vector2(cut, h)
		]
	)
	var shade := Color("0b191f")
	var brass := Color("d8b375")
	plate.draw_polygon(edge, PackedColorArray([tint, tint, tint, shade, shade, shade]))
	edge.append(edge[0])
	plate.draw_polyline(edge, Color("100e11"), 7, true)
	plate.draw_polyline(edge, brass, 2.5, true)
	plate.draw_line(Vector2(cut, 3), Vector2(w - cut, 3), Color("fff3c068"), 1.4, true)


## The same twelve panes surround the shop medallions and the two ends of the hand tray.
## The opening and frame are independent of the control's pointer target.
static func bezel(rect: Rect2, radius: float) -> Control:
	var frame := area(rect)
	frame.draw.connect(_draw_bezel.bind(frame, radius))
	return frame


static func _draw_bezel(frame: Control, radius: float) -> void:
	var at := frame.size * 0.5
	var lead := Color("0e1215")
	var gold := Color("d2ae73")
	var inner := frame.size.x * 0.5
	frame.draw_circle(at + Vector2(0, 5), radius + 5, Color("06060a9c"), true, -1, true)
	frame.draw_circle(at, radius + 3, lead, true, -1, true)
	frame.draw_circle(at, radius, Color("173537"), true, -1, true)
	frame.draw_arc(at, radius, 0, TAU, 96, gold, 3, true)
	frame.draw_arc(at, radius - 4, 0, TAU, 96, Color("947145"), 1.5, true)
	for i: int in 12:
		var direction := Vector2.from_angle(i * TAU / 12)
		var side := direction.orthogonal() * inner * 0.24
		var root := at + direction * inner
		var tip := at + direction * (radius - 6)
		var points := PackedVector2Array([root - side, tip, root + side, root - direction * 4])
		var pane := Color("e7bd74") if i % 2 == 1 else Color("98d6ca")
		var dim := pane.darkened(0.65)
		frame.draw_polygon(points, PackedColorArray([dim, pane, dim, dim]))
		frame.draw_polyline(points, Color("e8c98ca8"), 1.3, true)
		frame.draw_line(root, tip, lead, 1.25, true)
	frame.draw_circle(at, inner + 3, lead, true, -1, true)
	frame.draw_arc(at, inner + 1, 0, TAU, 96, gold, 2, true)
