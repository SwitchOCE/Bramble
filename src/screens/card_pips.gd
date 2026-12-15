class_name CardPips
extends Control
## Charge and Supply sit on the right-hand lead, above the Health pane. A golden
## Sentry can have more than a column of Supply. Wrap towards the painting so the
## pips never reach into the neighbouring card’s hit area.
const PER_COLUMN: int = 7
const STEP: float = 14.0
const CENTRE_Y: float = 93.0
const SIDE: float = 12.0
## A Supply crate's corner, against its side.
const CRATE_ROUND: float = 0.2


## The pips for a card of `height`, sized to the whole card. Null for no pips.
static func make(pips: Array[Dictionary], height: float) -> CardPips:
	if pips.is_empty():
		return null
	var node: CardPips = CardPips.new()
	node.name = "Pips"
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size = GlassCard.card_size(height)
	var k: float = height / L1Layout.number("card.h")
	var step: float = STEP * k
	var side: float = SIDE * k
	var edge: float = node.size.x
	for group: Dictionary in pips:
		var kind: String = str(group["kind"])
		var total: int = GlassPieces.as_int(group["total"])
		var left: int = GlassPieces.as_int(group["left"])
		var columns: int = ceili(total / float(PER_COLUMN))
		for n: int in total:
			var column: int = floori(n / float(PER_COLUMN))
			var count: int = mini(PER_COLUMN, total - column * PER_COLUMN)
			var row: float = n % PER_COLUMN - (count - 1) * 0.5
			var centre := Vector2(edge - step * column, CENTRE_Y * k + step * row)
			var pip: Control = _pip(kind, side, n >= left)
			pip.name = "Pip_%s_%d%s" % [kind, n, "_spent" if n >= left else ""]
			pip.position = centre - Vector2.ONE * side * 0.5
			node.add_child(pip)
		edge -= step * columns
	return node


## One pip: a round Charge pip or a square Supply crate, lit or spent.
static func _pip(kind: String, side: float, spent: bool) -> Control:
	var pip: Control = Control.new()
	pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pip.size = Vector2.ONE * side
	var family: Dictionary = KeywordStyle.family("Charge" if kind == "charge" else "Supply")
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(str(family["light"]))
	box.border_color = KeywordStyle.INK
	box.set_border_width_all(maxi(1, roundi(side / 6.0)))
	var radius: float = side / 2.0 if kind == "charge" else side * CRATE_ROUND
	box.set_corner_radius_all(roundi(radius))
	pip.draw.connect(
		func() -> void:
			pip.draw_style_box(box, Rect2(Vector2.ZERO, pip.size))
			var points := PackedVector2Array(
				[Vector2(0.2, 0.5), Vector2(0.5, 0.18), Vector2(0.8, 0.5), Vector2(0.5, 0.82)]
			)
			pip.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * side)
			pip.draw_polygon(
				points,
				PackedColorArray(
					[Color("178577"), Color("fffce2"), Color("79faea"), Color("0a584e")]
				)
			)
	)
	if spent:
		pip.modulate.a = KeywordStyle.SPENT_ALPHA
	return pip
