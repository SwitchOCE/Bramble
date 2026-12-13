extends Node2D
## A keepsake lights the shoulder of each beneficiary on the existing fight clock.
## Shell and Horn travel with a unit. A Crest belongs to the slot, even if empty.

const Art := preload("res://tools/shop_trial/grove_keepsake_view_art.gd")
const Keeps := preload("res://tools/shop_trial/grove_keepsakes.gd")
const LIFE := 42


class Mark:
	extends Node2D

	var id: StringName
	var frame: int
	var at: Vector2
	var unit := ""
	var pose := Transform2D.IDENTITY


var marks: Array[Mark] = []
var _lit: Array[Mark] = []
var _screen: FightScreen
var _clock := 0.0
var _outline: PackedVector2Array


func clear() -> void:
	for mark: Mark in marks:
		mark.hide()
		mark.queue_free()
	marks.clear()
	_lit.clear()
	hide()


func read(screen: FightScreen, plan: FightTimeline) -> void:
	_screen = screen
	for i: int in plan._events.size():
		var event: Dictionary = plan._events[i]
		if event.type != "trigger" or event.uid != -1 or event.mechanic not in Keeps.IDS:
			continue
		var id := StringName(str(event.mechanic))
		var side := CoreUtil.to_int(event.side)
		if id == Keeps.HORN:
			_hoppers(plan, i, side)
		else:
			_reward(plan, i, side, id)
	if not marks.is_empty():
		_outline = L1CardFace.unit_outline(screen.card_box())
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## The Guard that earned the counter is also the source of every Hopper
## called by this Horn. A different summoner can act in the same queue.
func _hoppers(plan: FightTimeline, trigger: int, side: int) -> void:
	var hoppers: Array[int] = []
	for i: int in range(trigger + 1, plan._events.size()):
		var event: Dictionary = plan._events[i]
		if event.get("side", -1) != side:
			continue
		if event.type == "summon" and event.id == Keeps.Locust.HOPPER:
			hoppers.append(i)
		elif event.type == "player_counter" and event.key == Keeps.TOTAL:
			for j: int in hoppers:
				var arrival: Dictionary = plan._events[j]
				if arrival.source_uid == event.source_uid:
					_mark(plan, j, Keeps.HORN)
			return


## A unit that already has Molt gets another use without gaining a keyword.
## A recorded opponent can trigger Crest but cannot keep a Renown award.
func _reward(plan: FightTimeline, trigger: int, side: int, id: StringName) -> void:
	for i: int in range(trigger + 1, plan._events.size()):
		var event: Dictionary = plan._events[i]
		if event.get("side", -1) != side:
			continue
		if event.type in ["trigger", "attack", "death"]:
			return
		if event.get("source_uid", -1) != -1:
			continue
		if id == Keeps.SHELL and event.type == "uses" and event.key == Keeps.Locust.MOLT:
			_mark(plan, i, id)
			return
		if id == Keeps.CREST and event.type == "renown":
			if event.permanent:
				_mark(plan, i, id)
			return


func _mark(plan: FightTimeline, i: int, id: StringName) -> void:
	var event: Dictionary = plan._events[i]
	var at := _screen.unit_xy(CoreUtil.to_int(event.side), CoreUtil.to_int(event.slot))
	var frame := plan._reveal[i]
	for other: Mark in marks:
		if other.id == id and other.at == at and other.frame == frame:
			return
	var mark := Mark.new()
	mark.id = id
	mark.frame = frame
	mark.at = at
	if id != Keeps.CREST:
		mark.unit = "u%d" % event.uid
	mark.z_as_relative = false
	mark.z_index = 1
	mark.hide()
	add_child(mark)
	mark.draw.connect(_seal.bind(mark))
	marks.append(mark)


func sync(clock: float) -> bool:
	_clock = clock
	_lit.clear()
	# Resting seals sit under a lunge. Only lift a seal with its own bearer.
	for mark: Mark in marks:
		if clock < mark.frame or clock >= mark.frame + LIFE:
			mark.hide()
			continue
		mark.pose = Transform2D(0.0, mark.at)
		if not mark.unit.is_empty():
			var card := _screen._kept_node(mark.unit)
			if card == null:
				mark.hide()
				continue
			mark.pose = card.get_transform()
			mark.z_index = card.z_index + 1
		mark.show()
		mark.queue_redraw()
		_lit.append(mark)
	visible = not _lit.is_empty()
	return visible


## A short gleam runs along the lead from the seal to the pointed crown.
## Leave the Reserve ribbon, damage burst and both lower discs clear.
func _seal(mark: Mark) -> void:
	var id := mark.id
	var pose := mark.pose
	var age := _clock - mark.frame
	var light := Art.tint(id)
	var alpha := smoothstep(0, 5, age) * (1.0 - smoothstep(LIFE - 12, LIFE, age))
	var rise := GlassMotion.bezier(GlassMotion.OUT, age / 10.0)
	var at := pose * (_outline[1] + Vector2(-16, 44 if id == Keeps.SHELL else 18))
	var tip := pose * _outline[0]
	var edge := pose * _outline[1]
	var end := edge.lerp(tip, smoothstep(3, 17, age))
	var line := PackedVector2Array([at, edge, end])
	mark.draw_polyline(line, Color("21152b", alpha), 6, true)
	mark.draw_polyline(line, Color(light, alpha), 3, true)
	mark.draw_circle(end, 5, Color("fff8d7", alpha), true, -1, true)
	var size := 0.58 + 0.50 * rise - 0.08 * smoothstep(10, 18, age)
	mark.draw_set_transform(at, -0.24 * (1.0 - rise), Vector2.ONE * size)
	mark.draw_circle(Vector2.ZERO, 42, Color(light, alpha * 0.23), true, -1, true)
	mark.draw_circle(Vector2.ZERO, 37, Color(light, alpha), true, -1, true)
	mark.draw_texture_rect(
		Art.texture(id), Rect2(-35, -35, 70, 70), false, Color(Color.WHITE, alpha)
	)
