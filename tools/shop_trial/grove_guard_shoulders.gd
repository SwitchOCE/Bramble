extends Control
## Continue the lead into the flared shoulders of the Guard post's shield.
## The original face, including any gilt, sits above both pieces.

const Glass := preload("res://tools/shop_trial/guard_glass.gd")

var rival := false:
	set(value):
		if value != rival:
			rival = value
			queue_redraw()


func _ready() -> void:
	name = "GuardShoulders"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	var card := get_parent() as GlassCard
	scale = card.size / L1CardFace.draw_size()


func _draw() -> void:
	var top := 250.0 if rival else 0.0
	var dy := -1.0 if rival else 1.0
	draw_set_transform(Vector2(0, top), 0.0, Vector2(1, dy))
	_shoulder()
	draw_set_transform(Vector2(140, top), 0.0, Vector2(-1, dy))
	_shoulder()


func _shoulder() -> void:
	var crest := Vector2(70, -4)
	var lip := Vector2(32, 10)
	var tip := Vector2(-3, 11)
	var heel := Vector2(-3, 63)
	var end := Vector2(2, 103)
	var seat := Vector2(3, 41)
	var join := Vector2(29, 27)
	var rim := PackedVector2Array([crest, lip, tip, heel, end])
	draw_polyline(rim, Glass.LEAD, 9.0, true)
	draw_colored_polygon(PackedVector2Array([crest, lip, join, Vector2(70, 7)]), Color("2e8c89"))
	draw_polygon(
		PackedVector2Array([lip, tip, join]),
		PackedColorArray([Glass.TEAL, Color("b3efdd"), Color("348a90")])
	)
	draw_polygon(
		PackedVector2Array([tip, seat, join]),
		PackedColorArray([Color("358990"), Color("195462"), Glass.TEAL])
	)
	draw_colored_polygon(PackedVector2Array([tip, heel, end, seat]), Color("22595d"))
	draw_polyline(PackedVector2Array([lip, join, tip, seat]), Glass.LEAD, 2, true)
	draw_polyline(rim, Glass.SILVER, 3.5, true)
	draw_line(lip, tip, Glass.LIGHT, 2.0, true)
