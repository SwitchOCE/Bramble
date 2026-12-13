extends Node2D
## Shell and Horn travel with a unit. A Crest belongs to the slot, even if empty.
## The Standard stays on the slot until a different unit borrows the fallen one's Attack.

const Art := preload("res://tools/shop_trial/grove_keepsake_view_art.gd")
const Keeps := preload("res://tools/shop_trial/grove_keepsakes.gd")
const LIFE := 42


class Mark:
	extends Node2D

	var id: StringName
	var frame: int
	var land: int
	var amount: int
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
		if event.type == "death" and event.has("standard_attack"):
			_mark(plan, i, Keeps.STANDARD)
			continue
		if event.type != "trigger" or event.uid != -1 or event.mechanic not in Keeps.IDS:
			continue
		var id := StringName(str(event.mechanic))
		var side := CoreUtil.to_int(event.side)
		if id == Keeps.HORN:
			_hoppers(plan, i, side)
		elif id != Keeps.STANDARD:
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


## A return can have a new UID and still be the donor. Follow the recorded
## replacement, even if it lands on the same frame as the arrival.
func _standard(mark: Mark, plan: FightTimeline, i: int) -> void:
	var donor: Dictionary = plan._events[i]
	mark.amount = CoreUtil.to_int(donor.standard_attack)
	mark.land = -1
	for j: int in range(i + 1, plan._events.size()):
		var event: Dictionary = plan._events[j]
		if event.type != "stats" or event.get("mechanic") != Keeps.STANDARD:
			continue
		if event.side == donor.side and event.source_uid == donor.uid:
			mark.unit = "u%d" % event.uid
			mark.land = plan._reveal[j]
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
	mark.land = frame
	mark.at = at
	if id == Keeps.STANDARD:
		_standard(mark, plan, i)
	elif id != Keeps.CREST:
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
		if clock < mark.frame or (mark.land >= 0 and clock >= mark.land + LIFE):
			mark.hide()
			continue
		mark.pose = Transform2D(0.0, mark.at)
		if not mark.unit.is_empty() and clock >= mark.land:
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
	if id == Keeps.STANDARD:
		_pennant(mark)
		return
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


## Draw from the departing Attack disc up to the pin, then back down around
## the borrower's disc. A long wait leaves just a quiet pin on the slot.
func _pennant(mark: Mark) -> void:
	var age := _clock - mark.frame
	var held := _clock - mark.land
	var taken := mark.land >= 0 and held >= 0
	var rise := GlassMotion.bezier(GlassMotion.OUT, (age - 3) / 10.0)
	var awake := 1.0
	# Keep the ribbon open across an immediate replacement. Fold it out of
	# the way for a long wait, such as a Molt or a chain of gifts.
	if mark.land < 0 or mark.land - mark.frame > 60:
		awake = 1.0 - smoothstep(17, 27, age)
		if mark.land >= 0:
			awake = maxf(awake, smoothstep(-17, -5, held))
	var alpha := smoothstep(1, 5, age)
	if taken:
		alpha *= 1.0 - smoothstep(LIFE - 12, LIFE, held)
	var disc := GlassCard.stat_disc("attack")
	var at := Vector2(disc.x, disc.y)
	var pin := at + Vector2(-9 + 7 * awake, -26 - 28 * rise)
	var pose := mark.pose.scaled_local(
		Vector2.ONE * _screen.card_box().y / L1CardFace.draw_size().y
	)
	mark.draw_set_transform_matrix(pose)
	if age < 12:
		_rim(mark, at, disc.z + 9, age / 12, false)
	if taken and held < 17:
		_rim(mark, at, disc.z + 9, held / 17, true)
	var show_words := smoothstep(7, 13, age) * awake * alpha
	if show_words > 0:
		var words := ("Borrows %d" if taken else "%d Attack") % mark.amount
		_ribbon(mark, pin, words, show_words)
	var scale_to := (0.54 + 0.46 * rise) * (0.65 + 0.35 * awake)
	mark.draw_set_transform_matrix(pose.translated_local(pin).scaled_local(Vector2.ONE * scale_to))
	var light := Art.tint(mark.id)
	alpha *= 0.7 + 0.3 * awake
	mark.draw_circle(Vector2.ZERO, 24, Color(light, alpha), true, -1, true)
	mark.draw_texture_rect(
		Art.texture(mark.id), Rect2(-22, -22, 44, 44), false, Color(Color.WHITE, alpha)
	)


func _rim(mark: Mark, at: Vector2, radius: float, t: float, taken: bool) -> void:
	var top := -PI / 2
	var start := t * t
	var end := 1 - (1 - t) * (1 - t)
	for side: float in [-1.0, 1.0]:
		var a := top + side * PI * (start if taken else 1 - start)
		var b := top + side * PI * (end if taken else 1 - end)
		mark.draw_arc(at, radius, a, b, 20, Color("172146"), 9, true)
		mark.draw_arc(at, radius, a, b, 20, Art.tint(mark.id), 5, true)
		mark.draw_circle(at + Vector2.from_angle(b) * radius, 4, Color("fffbdc"), true, -1, true)


## Keep the value above the two stat discs and below Reserve and the damage burst.
func _ribbon(mark: Mark, pin: Vector2, words: String, alpha: float) -> void:
	var edge := PackedVector2Array(
		[
			pin + Vector2(0, -13),
			pin + Vector2(105, -13),
			pin + Vector2(114, 5),
			pin + Vector2(105, 23),
			pin + Vector2(0, 23)
		]
	)
	mark.draw_colored_polygon(edge, Color("162449", alpha))
	mark.draw_polyline(edge, Color("0e1328", alpha), 6, true)
	mark.draw_polyline(edge, Color(Art.tint(mark.id), alpha), 2, true)
	var font := GlassPieces.body_font(700, true)
	if font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > 80:
		words = str(mark.amount)
	var px := 23
	while px > 12 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 80:
		px -= 1
	var baseline := 5 + roundf((font.get_ascent(px) - font.get_descent(px)) / 2)
	mark.draw_string(
		font,
		pin + Vector2(25, baseline),
		words,
		HORIZONTAL_ALIGNMENT_CENTER,
		80,
		px,
		Color("fff5d9", alpha)
	)
