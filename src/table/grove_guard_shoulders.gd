extends Control
## The small shield belongs to the fighter. The larger matching shield on the
## Guard post stays with the slot when the player lifts its occupant.

const Glass := preload("res://src/table/guard_glass.gd")

var rival := false:
	set(value):
		if value != rival:
			rival = value
			queue_redraw()


func _ready() -> void:
	name = "GuardShoulders"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := get_parent() as GlassCard
	scale = card.size / L1CardFace.draw_size()
	size = Vector2(28, 34)
	position = Vector2(-4, 28) * scale
	for child: Node in card.get_children():
		var mark := child as KeywordMark
		if mark != null and mark.compact and mark.term.get("id") == "taunt":
			mark.emblem = self
			break


func _draw() -> void:
	Glass.draw_shield(self, size * 0.5, 0.34, Color("ffe6b8") if rival else Glass.LIGHT)
