class_name L1ShopArch
extends GlassBox
## Each permanent bay carries the offer's tier tab and brass trim. Its recess, tinted stone,
## halo and pool of light breathe together. Empty arches go dark and lose their tab.

const STONE_SHADER: Shader = preload("res://src/glass/l1_stone_tint.gdshader")

## The tier of the card in the arch, 0 for none.
var tier: int = 0:
	set(value):
		if tier != value:
			tier = value
			_light_up()
			queue_redraw()
## The arch's place in the row, which staggers its breath against its neighbours'.
var place: int = 0:
	set(value):
		if place != value:
			place = value
			_light_up()

var _recess: L1Light
var _stone: Control
var _spill: L1Light
var _pool: L1Light
var _halo: L1Light
var _tab: Control
var _number: GlassText


static func make(_bonus: Dictionary, box: Vector2) -> GlassBox:
	var slot: L1ShopArch = L1ShopArch.new()
	slot.box_size = box
	slot.size = box
	return slot


func _ready() -> void:
	var opening: Rect2 = _opening()
	_recess = L1Light.make(L1Light.Shape.ARCH, opening, Color.WHITE, "Recess")
	var radius: float = opening.size.x * L1Layout.number("shop.arch.radius_share")
	var half: float = opening.size.x / 2.0
	_recess.arch(radius, sqrt(radius * radius - pow(radius - half, 2.0)))
	add_child(_recess)
	_stone = Control.new()
	_stone.name = "Stone"
	_stone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stone_mat: ShaderMaterial = ShaderMaterial.new()
	stone_mat.shader = STONE_SHADER
	_stone.material = stone_mat
	_stone.draw.connect(_draw_stone)
	add_child(_stone)
	_spill = L1Light.make(L1Light.Shape.ARCH, opening, Color.WHITE, "Spill")
	_spill.arch(radius, sqrt(radius * radius - pow(radius - half, 2.0))).outside_only(true)
	add_child(_spill)
	var pool: Rect2 = Rect2(
		Vector2(
			(opening.size.x - L1Layout.number("light.shop.pool.w")) / 2.0 + opening.position.x,
			(
				L1Layout.number("light.shop.pool.y")
				- L1Layout.number("shop.arch.y")
				- L1Layout.number("shop.unit.down")
				- L1Layout.number("light.shop.pool.h") / 2.0
			)
		),
		Vector2(L1Layout.number("light.shop.pool.w"), L1Layout.number("light.shop.pool.h"))
	)
	_pool = L1Light.make(L1Light.Shape.ELLIPSE, pool, Color.WHITE, "Pool")
	add_child(_pool)
	_halo = L1Light.make(L1Light.Shape.CARD, Rect2(Vector2.ZERO, box_size), Color.WHITE, "Halo")
	add_child(_halo)
	_tab = L1ColumnArt.area(Rect2(-16, 0, 34, 42))
	_tab.name = "TierTab"
	_tab.draw.connect(_draw_tab)
	_number = L1ColumnArt.text("", 23, Color.WHITE)
	_number.name = "OfferTier"
	_number.lining = true
	_tab.add_child(_number)
	add_child(_tab)
	_light_up()


## An empty recess has the same diamond panes as the side windows.
## The projecting stone casts a shadow at the crown and along the sill.
func _draw() -> void:
	if tier > 0:
		return
	var opening := _opening()
	var head := GlassPieces.texture("l1/l1z-headglass-slate.png")
	var panes := GlassPieces.texture("l1/l1z-quarry-slate.jpg")
	var cut := Vector2.DOWN * opening.size.x
	var middle := Color("b79984")
	_panes(head, Rect2(opening.position, Vector2.ONE * cut.y), Color("473b36"), middle)
	_panes(panes, Rect2(opening.position + cut, opening.size - cut), middle, Color("332c29"))


func _panes(paint: Texture2D, rect: Rect2, top: Color, bottom: Color) -> void:
	var corners := Transform2D(0.0, rect.position) * GlassParts.rect_poly(rect.size)
	var crop := Vector2(1.0, paint.get_size().aspect() / rect.size.aspect())
	var shade := PackedColorArray([top, top, bottom, bottom])
	draw_polygon(corners, shade, GlassParts.rect_poly(crop), paint)


## The opening in the slot's pixels (the slot's origin is its card's top left).
static func _opening() -> Rect2:
	return Rect2(
		-Vector2(L1Layout.number("shop.unit.inset"), L1Layout.number("shop.unit.down")),
		Vector2(L1Layout.number("shop.arch.w"), L1Layout.number("shop.arch.h"))
	)


func _draw_stone() -> void:
	var opening := _opening()
	_stone.draw_texture_rect(GlassPieces.texture("l1/l1z-arch.png"), opening.grow(3), false)
	L1Room.edge(_stone, _arch(opening), 4)
	var inset := _arch(opening.grow(-6))
	var enamel := Color(L1Layout.shop_tint(tier), 1.0) if tier > 0 else Color("4a5b63")
	_stone.draw_polyline(inset, enamel, 2, true)
	for side: float in [-1, 1]:
		var at := opening.get_center() + Vector2(side * (opening.size.x * 0.5 - 5), -42)
		L1Room.stone(_stone, at, 6)


## Two quadratic shoulders meet at the crown. The cropped corners end at the price rail.
static func _arch(rect: Rect2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var tip := Vector2(rect.get_center().x, rect.position.y)
	for side: float in [-1, 1]:
		var x := tip.x + side * rect.size.x * 0.5
		var corner := Vector2(x - side * 26, rect.end.y)
		var foot := Vector2(x, rect.end.y - 24)
		var bend := Vector2(x, tip.y + 35)
		var shoulder := Vector2(x, tip.y + 94)
		if side < 0:
			points.append(corner)
			points.append(foot)
		for i: int in range(0 if side < 0 else 1, 17):
			var t := i / 16.0 if side < 0 else 1.0 - i / 16.0
			points.append(shoulder.lerp(bend, t).lerp(bend.lerp(tip, t), t))
		if side > 0:
			points.append(foot)
			points.append(corner)
	return points


func _draw_tab() -> void:
	var rim := GlassBox.hexagon(Rect2(Vector2.ZERO, _tab.size), 0.22)
	_tab.draw_colored_polygon(rim, Color("0e1721"))
	rim.append(rim[0])
	_tab.draw_polyline(rim, Color("130e10"), 5, true)
	_tab.draw_polyline(rim, _number.colour, 2, true)


## The tier's colour and strength a (buy-screen-l1.md §9), and each light a share of a.
func _light_up() -> void:
	if _recess == null:
		return
	var lit: bool = tier > 0
	var tint: Color = L1Layout.shop_tint(tier) if lit else Color.BLACK
	var a: float = tint.a if lit else 0.0
	var colour: Color = Color(tint, 1.0)
	_stone.queue_redraw()
	_tab.visible = lit
	if lit:
		_number.colour = colour.lightened(0.29)
		L1ColumnArt.fit_number(_number, str(tier), 23, _tab.size * 0.5, 28)
		_tab.queue_redraw()
	var period: float = L1Layout.number("light.shop.breathe.period")
	var depth: float = L1Layout.shop_breath(tier)
	var phase: float = place * L1Layout.number("light.shop.breathe.phase_step")
	var additive: float = L1Layout.number("light.shop.additive")
	for each: L1Light in [_recess, _spill, _pool, _halo]:
		each.colour = colour
		each.visible = lit or each == _recess
		each.blend(additive).breathe(period, depth, phase)
	_spill.blend(L1Layout.number("light.shop.spill.additive"))
	_spill.glow(
		Vector3(
			L1Layout.number("light.shop.spill.grow"),
			L1Layout.number("light.shop.spill.blur"),
			L1Layout.number("light.shop.spill.share") * a
		)
	)
	var shadow := L1Layout.colour("shop.arch.recess_colour")
	if not lit:
		shadow.a = 0.56
	_recess.glow(Vector3.ZERO).fill_inside(
		shadow,
		L1Layout.number("shop.arch.recess_grow"),
		Rect2(
			L1Layout.number("light.shop.recess.cx"),
			L1Layout.number("light.shop.recess.cy"),
			L1Layout.number("light.shop.recess.rx"),
			L1Layout.number("light.shop.recess.ry")
		),
		Vector4(
			L1Layout.number("light.shop.recess.centre_share") * a,
			L1Layout.number("light.shop.recess.mid_share") * a,
			L1Layout.number("light.shop.recess.rim_share") * a,
			L1Layout.number("light.shop.recess.mid_stop")
		)
	)
	_pool.glow(
		Vector3(
			0.0,
			L1Layout.number("light.shop.pool.blur"),
			L1Layout.number("light.shop.pool.share") * a
		)
	)
	_halo.glow(
		Vector3(
			L1Layout.number("light.shop.halo.grow"),
			L1Layout.number("light.shop.halo.blur"),
			L1Layout.number("light.shop.halo.share") * a
		)
	)
	var stone: ShaderMaterial = _stone.material as ShaderMaterial
	stone.set_shader_parameter("tint", colour)
	stone.set_shader_parameter("amount", L1Layout.number("light.shop.stone.share") * a)
	stone.set_shader_parameter("motion", Vector3(period, depth, phase))


## The lights, for tests and the film: Recess, Spill, Pool and Halo.
func light(light_name: String) -> L1Light:
	return get_node_or_null(light_name) as L1Light
