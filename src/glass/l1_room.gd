class_name L1Room
extends Control
## The painted room for the recruit screen. Gradients here are the room's shading and shadows.

const TABLE_FINISH: Shader = preload("res://src/glass/l1_table.gdshader")
const LANCET: Shader = preload("res://src/glass/l1_lancet.gdshader")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_build_table()
	_add_column(0.0, "slate")
	_add_column(L1Layout.middle().end.x, "moss")


func _draw() -> void:
	_draw_middle(L1Layout.middle())


func _draw_middle(middle: Rect2) -> void:
	var wall: Rect2 = middle
	wall.size.y = L1Layout.number("room.wall.h")
	var wall_tile: float = L1Layout.number("room.wall.tile")
	_tiles(_piece("l1r-wall.jpg"), wall, Vector2.ONE * wall_tile)
	_gradient(wall, Color(0.039, 0.051, 0.071, 0.55), Color(0.039, 0.051, 0.071, 0.38))
	var course: Rect2 = wall
	course.size.y = L1Layout.number("room.wall.foot")
	course.position.y = wall.end.y - course.size.y
	_gradient(course, Color("5a5f63"), Color("33373a"))

	_draw_inlay(Rect2(wall.position.x, wall.end.y, wall.size.x, L1Layout.number("room.table.h")))
	draw_texture_rect(_piece("l1z-board.png"), L1Layout.rect("shop.tablet"), false)


func _build_table() -> void:
	var top := L1Layout.middle()
	top.position.y = L1Layout.number("room.wall.h")
	top.size.y = L1Layout.number("room.table.h")
	_set_surface(top, 0.0)


## One fixed surface under the room's drawing. The paint, grain and light all use stage
## coordinates so they stay registered when the viewport scales or the cards move.
func _set_surface(top: Rect2, rail: float) -> void:
	var finish := ShaderMaterial.new()
	finish.shader = TABLE_FINISH
	finish.set_shader_parameter("table_size", top.size)
	finish.set_shader_parameter("rail", rail)
	finish.set_shader_parameter("edge", _piece("l1p-table-edge.jpg"))
	var surface := ColorRect.new()
	surface.name = "Table"
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.show_behind_parent = true
	surface.position = top.position
	surface.size = L1Layout.middle().end - top.position
	if rail == 0.0:
		finish.set_shader_parameter("leather", _piece("l1r-leather.jpg"))
		finish.set_shader_parameter("lip", L1Layout.number("room.edge.h"))
	finish.set_shader_parameter("extent", surface.size)
	finish.set_shader_parameter("timber", _piece("l1p-oak-top.jpg"))
	surface.material = finish
	add_child(surface)


func _draw_inlay(top: Rect2) -> void:
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var axis := Vector2(sx, sy)
			var origin := top.get_center() - top.size * axis / 2
			draw_set_transform(origin, 0.0, axis)
			_sprig()
	draw_set_transform(Vector2.ZERO)


## Walnut and maple slips set into the clipped corner. Split each leaf at the midrib
## so the two halves catch the window differently, as in book-matched veneer.
func _sprig() -> void:
	var stem := PackedVector2Array(
		[
			Vector2(38, 114),
			Vector2(42, 91),
			Vector2(50, 76),
			Vector2(62, 63),
			Vector2(80, 51),
			Vector2(101, 43),
			Vector2(124, 38),
			Vector2(163, 34),
		]
	)
	draw_polyline(stem, Color("1f120dd0"), 4.0, true)
	draw_polyline(stem, Color("9e7447d0"), 1.8, true)
	_leaf(Vector2(42, 91), Vector2(36, 147), 7)
	_leaf(Vector2(55, 70), Vector2(62, 118), 8)
	_leaf(Vector2(70, 58), Vector2(105, 100), 12)
	_leaf(Vector2(89, 48), Vector2(147, 63), 9)
	_leaf(Vector2(124, 38), Vector2(196, 33), 7)


func _leaf(root: Vector2, tip: Vector2, width: float) -> void:
	var d := tip - root
	var rib := d.orthogonal().normalized() * width
	var middle := root + d * 0.5 + rib * 0.36
	for side: float in [1.0, -1.0]:
		var rise := rib * side
		var edge := PackedVector2Array(
			[
				root,
				root + d * 0.16 + rise * 0.64,
				middle - d * 0.06 + rise,
				middle - d * 0.02 + rise * 0.7,
				middle + d * 0.18 + rise * 0.77,
				middle + d * 0.21 + rise * 0.51,
				tip,
			]
		)
		var tone := Color("947044a8") if side > 0 else Color("5b3922c5")
		var half := edge.duplicate()
		half.append(middle)
		draw_colored_polygon(half, tone)
		draw_polyline(edge, Color("190e08bc"), 1.6, true)
	var vein := PackedVector2Array([root, middle, tip])
	draw_polyline(vein, Color("b58e5f8a"), 1.1, true)


## Behind the room so the fight's plates and the recruit HUD both sit over the glass.
func _add_column(x: float, hue: String) -> void:
	var window := ColorRect.new()
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.show_behind_parent = true
	window.position.x = x
	window.size = Vector2(L1Layout.number("column.w"), L1Layout.stage_size().y)
	var glass := ShaderMaterial.new()
	glass.shader = LANCET
	glass.set_shader_parameter("quarry", _piece("l1z-quarry-%s.jpg" % hue))
	glass.set_shader_parameter("head", _piece("l1z-headglass-%s.png" % hue))
	glass.set_shader_parameter("pier", _piece("l1p-pier.jpg"))
	glass.set_shader_parameter("stage_size", window.size)
	glass.set_shader_parameter("head_h", L1Layout.number("column.head.h"))
	glass.set_shader_parameter("tile_h", L1Layout.number("column.tile.h"))
	glass.set_shader_parameter("strip", L1Layout.number("column.mullion.w"))
	glass.set_shader_parameter("bar", L1Layout.number("column.transom.h"))
	glass.set_shader_parameter("moss", hue == "moss")
	window.material = glass
	add_child(window)


func _tiles(texture: Texture2D, area: Rect2, tile_size: Vector2, tint: Color = Color.WHITE) -> void:
	for y: int in ceili(area.size.y / tile_size.y):
		for x: int in ceili(area.size.x / tile_size.x):
			var tile: Rect2 = Rect2(area.position + Vector2(x, y) * tile_size, tile_size)
			_crop(texture, tile, area, tint)


func _crop(texture: Texture2D, tile: Rect2, area: Rect2, tint: Color = Color.WHITE) -> void:
	var visible_area: Rect2 = area.intersection(tile)
	var scale_to_source: Vector2 = texture.get_size() / tile.size
	var source: Rect2 = Rect2(
		(visible_area.position - tile.position) * scale_to_source,
		visible_area.size * scale_to_source
	)
	draw_texture_rect_region(texture, visible_area, source, tint)


func _gradient(area: Rect2, start: Color, end: Color, horizontal: bool = false) -> void:
	var corners: PackedVector2Array = GlassParts.rect_poly(area.size)
	for i: int in corners.size():
		corners[i] += area.position
	var colours: PackedColorArray = (
		PackedColorArray([start, end, end, start])
		if horizontal
		else PackedColorArray([start, start, end, end])
	)
	draw_polygon(corners, colours)


static func _piece(file: String) -> Texture2D:
	return GlassPieces.texture("l1/" + file)
