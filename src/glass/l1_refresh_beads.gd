class_name L1RefreshBeads
extends Control
## The number of paid refreshes left at the displayed price. RecruitMotion hands the
## same counter the previous step during the press, then the new one on release.

const PLATE := Rect2(-53, 13, 44, 34)

var step: Vector2i
var _count: GlassText


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate := L1ColumnArt.plaque(PLATE, Color("245650"))
	add_child(plate)
	_count = L1ColumnArt.text("", 22, Color("c3fff0"))
	_count.name = "RefreshCount"
	_count.lining = true
	add_child(_count)


func show_step(value: Vector2i) -> void:
	step = value
	L1ColumnArt.fit_number(_count, str(step.y), 22, PLATE.get_center(), 30)
