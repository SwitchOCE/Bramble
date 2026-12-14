extends FightGains
## Dress the fight's own numbers. Their clocks, travelling gifts, combos,
## held deaths and the portrait strike still belong to FightScreen.

const LEAD := Color("100f11")
const BONE := Color("fff7dc")
## Neighbouring Health and Attack discs are just over 64 stage pixels apart.
const GAIN_SPAN := 62.0

var _plan: FightTimeline
var _replaced_at: Dictionary[String, int] = {}


static func dress(node: Node) -> void:
	if node.name == &"ResultHit" or str(node.name).begins_with("Hit_"):
		_inlay(node as Control, false)


func _tag(id: String, words: String) -> Control:
	var tag := super(id, words)
	_inlay(tag, true)
	return tag


## A single source giving both stats used to launch the figures on top of
## each other. Keep the arc but leave from the two sides of its window.
func _cause_xy(flight: Dictionary, card: GlassCard, stat: String) -> Vector2:
	var origin := super(flight, card, stat)
	var gain := _screen._schedule.gains[CoreUtil.to_int(flight["gain"])]
	var stats: Dictionary = gain["stats"]
	var cause: Dictionary = flight["cause"]
	if stats.size() > 1 and cause.is_empty() and _screen._kept_node(str(flight["source"])) != null:
		origin.x += _disc_local(card, stat).x - card.size.x / 2.0
	return origin


func draw(schedule: FightTimeline, n: float) -> void:
	super(schedule, n)
	for held: Dictionary in _tags.values():
		var tag: Control = held["node"]
		_limit_pop(tag)
	# FightScreen has just posed the bursts. If the same card is hit
	# again before the last number fades, let the new one take its place.
	if _screen._bursts_on.is_empty():
		return
	if _plan != schedule:
		_read_replacements(schedule)
	var latest := {}
	for live: Dictionary in _screen._bursts_on:
		var hit: Control = live["node"]
		if not hit.visible or not hit.has_node("Inlay"):
			continue
		var key: String = live["key"]
		if _replaced_at.has(key):
			# Cap this frame's normal opacity. A replay can revisit any frame.
			var left := (_replaced_at[key] - n) / FightScreen.BURST_FADE_F
			hit.modulate.a = minf(hit.modulate.a, maxf(0.0, left))
		var previous: Control = latest.get(key)
		if previous != null:
			previous.hide()
		latest[key] = hit


## Leave a fatal hit over the empty slot, but finish its fade before a
## different fighter steps in. Even a returning unit has a new fight uid.
func _read_replacements(schedule: FightTimeline) -> void:
	_plan = schedule
	_replaced_at.clear()
	var fallen: Dictionary[Vector2i, String] = {}
	for i: int in schedule._events.size():
		var event: Dictionary = schedule._events[i]
		if event.type not in ["death", "reserve", "return", "summon"]:
			continue
		var seat := Vector2i(CoreUtil.to_int(event.side), CoreUtil.to_int(event.slot))
		if event.type == "death":
			fallen[seat] = "u%d" % event.uid
		elif fallen.has(seat):
			_replaced_at[fallen[seat]] = schedule._reveal[i]
			fallen.erase(seat)


## Keep a large tally's pop out of the next card, including its lead.
static func _limit_pop(tag: Control) -> void:
	var pane := tag.get_node_or_null("Inlay") as Control
	if pane != null:
		tag.scale = Vector2.ONE * minf(tag.scale.x, GAIN_SPAN / (pane.size.x + 5))


static func _inlay(host: Control, gain: bool) -> void:
	if host.has_node("Inlay") or host.get_child_count() == 0:
		return
	var label := host.get_child(-1) as GlassText
	# A destroy with no amount is a separate cue (e.g. the Toad's crack).
	if label == null:
		return
	host.self_modulate.a = 0
	if not gain:
		(host.get_node("Glass") as Control).hide()
		label.words = label.words.replace("-", "−")
	label.family = "display"
	label.weight = 900
	label.lining = true
	label.font_px = 29 if gain else 37
	label.colour = BONE
	label.stroke_colour = LEAD
	label.stroke_width = 3
	label.shadow = {}
	label.refresh()
	var limit := 48 if gain else 82
	while label.size.x > limit and label.font_px > 16:
		label.font_px -= 1
		label.refresh()
	var centre := host.size / 2.0
	if not gain and host.name != &"ResultHit":
		# One row above both tallies, below the Reserve ribbon. The two
		# sides of a trade normally start at different heights.
		var taken := host.size.x == 2 * GlassPieces.number("stage.fight.hit.taken_r")
		centre.y -= 8 if taken else 23
	var pane := Inlay.new()
	pane.name = "Inlay"
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pane.gain = gain
	pane.position = centre
	pane.size = Vector2(minf(label.size.x + 16, 58), 34) if gain else Vector2(label.size.x + 22, 44)
	host.add_child(pane)
	host.move_child(pane, 0)
	label.position = (centre - label.size / 2.0).round()


class Inlay:
	extends Control
	var gain: bool

	func _draw() -> void:
		# The same cut faces up on a gain, down on a hit.
		var w := size.x / 2.0
		var h := size.y / 2.0
		var side := -1.0 if gain else 1.0
		var shoulder := Vector2(w, side * (h - 3))
		var foot := Vector2(w, -side * (h - 8))
		var edge := Vector2(w - 8, -side * h)
		var tip := Vector2(0, side * (h + 6))
		var left := Vector2(-1, 1)
		var path := PackedVector2Array(
			[edge * left, edge, foot, shoulder, tip, shoulder * left, foot * left]
		)
		var light := Color("5ae5ae") if gain else Color("ff9374")
		var body := Color("167953") if gain else Color("c0272a")
		var deep := Color("063f3b") if gain else Color("691329")
		var colours := PackedColorArray([body, deep, deep, body, light, body, light])
		draw_polygon(path, colours)
		var cut := PackedVector2Array([shoulder * left, tip, shoulder])
		draw_polygon(cut, PackedColorArray([light, body, deep]))
		draw_line(shoulder * left, shoulder, Color(LEAD, 0.7), 2, true)
		path.append(path[0])
		draw_polyline(path, LEAD, 5, true)
		draw_polyline(path, light, 1.5, true)
