class_name L1Room
extends Control
## One painted window spans the fixed stage. The fight uses the same wood and glass
## without the fittings for the shop and the player's hand.


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _draw() -> void:
	var stage := Rect2(Vector2.ZERO, L1Layout.stage_size())
	draw_texture_rect(_piece("rose-window.webp"), stage, false, Color("dbced0"))
	draw_rect(stage, Color("12091838"))
	_draw_middle(L1Layout.middle())


func _draw_middle(_middle: Rect2) -> void:
	var centre := L1Layout.stage_size().x / 2.0
	# Keep the turn clear between the two runs of four portraits.
	band(self, Rect2(421, -36, 1078, 112))
	fillet(self, Vector2(centre, 78), 597)
	var hand := L1Layout.point("hand.count")
	var tray := Rect2(360, hand.y, 1200, 324)
	var outline := corners(tray, 70.0)
	var uv := PackedVector2Array()
	for point: Vector2 in outline:
		uv.append((point - tray.position) / tray.size)
	draw_colored_polygon(outline, Color("764a43"), uv, _piece("l1r-leather.jpg"))
	edge(self, outline, 5)
	var inset := corners(tray.grow(-10.0), 64.0)
	inset.append(inset[0])
	draw_polyline(inset, Color("dba25f7a"), 1.5, true)
	band(self, Rect2(hand - Vector2(76, 20), Vector2(152, 40)))
	for x: float in [-81.0, 81.0]:
		stone(self, hand + Vector2(x, 0), 8.0)
	for key: String in ["left.hero", "right.end_turn"]:
		var at := L1Layout.rect(key).get_center()
		rose(self, at, 94.0)


static func corners(box: Rect2, cut: float) -> PackedVector2Array:
	var p := box.position
	var q := box.end
	var x := Vector2.RIGHT * cut
	var y := Vector2.DOWN * cut
	return PackedVector2Array(
		[
			p + x,
			Vector2(q.x, p.y) - x,
			Vector2(q.x, p.y) + y,
			q - y,
			q - x,
			Vector2(p.x, q.y) + x,
			Vector2(p.x, q.y) - y,
			p + y
		]
	)


static func edge(on: CanvasItem, outline: PackedVector2Array, width: float) -> void:
	var ring := outline.duplicate()
	ring.append(ring[0])
	on.draw_polyline(ring, Color("100e14"), width + 5.0, true)
	on.draw_polyline(ring, Color("b7874b"), width, true)
	on.draw_polyline(ring, Color("f5dfa1"), 1.0, true)


static func band(on: CanvasItem, box: Rect2) -> void:
	var cut := minf(20.0, box.size.y * 0.35)
	var rim := corners(box, cut)
	var colours := PackedColorArray()
	for v: Vector2 in rim:
		colours.append(Color("273a43").lerp(Color("0a121b"), (v.y - box.position.y) / box.size.y))
	on.draw_polygon(rim, colours)
	edge(on, rim, 3.0)
	var inset := corners(box.grow(-5.0), cut - 3.0)
	inset.append(inset[0])
	on.draw_polyline(inset, Color("d5aa6f70"), 1.0, true)


static func stone(on: CanvasItem, at: Vector2, radius: float) -> void:
	var points := PackedVector2Array()
	for axis: Vector2 in [Vector2.UP, Vector2.RIGHT * 0.65, Vector2.DOWN, Vector2.LEFT * 0.65]:
		points.append(at + radius * axis)
	on.draw_colored_polygon(points, Color("60ddc5"))
	points.append(points[0])
	on.draw_polyline(points, Color("211820"), 3.0, true)
	on.draw_polyline(points, Color("edd8a4"), 1.0, true)


static func fillet(on: CanvasItem, at: Vector2, half_width: float) -> void:
	for direction: float in [-1.0, 1.0]:
		var axis := Vector2.RIGHT * direction
		var end := at + axis * half_width
		on.draw_line(at, end, Color("180e0b"), 5, true)
		on.draw_line(at, end, Color("c29862"), 1.5, true)
		for sign_y: float in [-1.0, 1.0]:
			var points := PackedVector2Array(
				[at + axis * 17, at + axis * 52 + Vector2(0, sign_y * 7), at + axis * 76]
			)
			on.draw_polyline(points, Color("eac993"), 1.5, true)
		stone(on, at + axis * 52, 5)
	stone(on, at, 10)


static func rose(on: CanvasItem, at: Vector2, radius: float) -> void:
	on.draw_circle(at, radius + 4.0, Color("100d10"), true, -1, true)
	on.draw_circle(at, radius, Color("122631"), true, -1, true)
	for i: int in 16:
		var axis := Vector2.RIGHT.rotated(TAU * i / 16.0)
		var side := axis.orthogonal() * radius * 0.16
		var inner := at + axis * radius * 0.78
		var points := PackedVector2Array([inner - side, at + axis * radius * 0.97, inner + side])
		on.draw_colored_polygon(points, Color("995e35") if i % 2 else Color("3b6872"))
		on.draw_polyline(points, Color("d6b471"), 1.3, true)
	for fraction: float in [1.0, 0.8]:
		on.draw_arc(at, radius * fraction, 0, TAU, 96, Color("dcb46b"), 2.5, true)


static func _piece(file: String) -> Texture2D:
	return GlassPieces.texture("l1/" + file)
