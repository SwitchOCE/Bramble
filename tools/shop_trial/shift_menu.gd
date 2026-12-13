extends Control
## Start a full run, browse its cards or choose a prepared shop under Practice.

signal chosen(variant: String, turn: int, rematch: bool)
signal challenge_requested
signal cards_requested
signal quit_requested

const Home := preload("res://tools/shop_trial/grove_home.gd")
const Framing := preload("res://tools/shop_trial/grove_result_framing.gd")
const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Opening := preload("res://tools/shop_trial/opening.gd")
const Flank := preload("res://tools/shop_trial/grove_flank.gd")
const Apple := preload("res://tools/shop_trial/grove_apple.gd")
const EARLIER := {
	Trial.STAMPED: ["Fixed rewards", "The reward tier locks when you make a triple."],
	Trial.VISITORS: ["Two visitors", "Two offers rise a tier every other turn."],
	Trial.CONTROL: ["Original shop", "Level before casting for a higher reward."],
}
const MINT := Color("afe5d8")
const INK := Color("eee4cb")
const AMBER := Color("ffd08b")

var comparing := false
var practicing := false
var challenge_seed := 0
var _stage: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	home()


func _page(pane: bool = true) -> void:
	if _stage != null:
		remove_child(_stage)
		_stage.queue_free()
	_stage = GlassUi.stage(self)
	GlassUi.backdrop(_stage)
	if pane:
		Framing.panel(_stage, Rect2(220, 135, 1480, 810))


func home() -> void:
	practicing = false
	comparing = false
	_page(false)
	var front := Home.new()
	_stage.add_child(front)
	var play := chosen.emit.bind(Trial.SHIFT, 1, false)
	front.build(_stage, play, practice, cards_requested.emit, quit_requested.emit)
	GlassUi.vignette(_stage)


func back() -> void:
	if comparing:
		practice()
	elif practicing:
		home()


func practice() -> void:
	practicing = true
	comparing = false
	_page()
	GlassUi.title(_stage, "Practice", 960, 162, 58, AMBER)
	GlassUi.title(_stage, "Take over on turn 7. Try a different move each time.", 960, 240, 29, INK)
	var spread := 448 if challenge_seed != 0 else 276
	_feature(
		"husk-sentry",
		"Play Husk Sentry",
		"Share a Guard post",
		960 - spread,
		chosen.emit.bind(Trial.SHIFT, Opening.RELIEF, false)
	)
	if challenge_seed == Apple.SEED:
		_feature(
			"crab-apple",
			"Play One Bad Apple",
			"Spend all 19 gold to level?",
			960,
			challenge_requested.emit,
			"thorn"
		)
	elif challenge_seed == Flank.SEED:
		_feature(
			"hedge-lancer",
			"Play Past the Guard",
			"Win for 6 gold or less",
			960,
			challenge_requested.emit,
			"badger"
		)
	elif challenge_seed != 0:
		_feature(
			"old-stump",
			"Play Eight Attack",
			"Win and reach tier 5",
			960,
			challenge_requested.emit,
			"thorn"
		)
	_feature(
		"horde-runner",
		"Play Horde-runner",
		"Pass Attack to a Mouse",
		960 + spread,
		chosen.emit.bind(Trial.SHIFT, Opening.RELIEF, true)
	)
	_button("Full game", 704, 822, 224, chosen.emit.bind(Trial.SHIFT, 1, false))
	_button("Earlier shops", 960, 822, 224, _earlier)
	_button("Back", 1216, 822, 224, home)
	GlassUi.vignette(_stage)


func _feature(
	id: String, words: String, teaser: String, x: int, begin: Callable, tribe := "locust"
) -> void:
	var featured := x == 960
	var box := GlassCard.card_size(342 if featured else 316)
	var face := L1CardFace.new()
	face.name = id
	face.build(box, GlassPieces.unit_art(tribe, id))
	face.position = (Vector2(x, 466) - box * 0.5).round()
	var light := L1Light.make(
		L1Light.Shape.CARD, face.get_rect(), AMBER if featured else MINT, id + "_light"
	)
	light.glow(Vector3(3, 16, 0.41), Vector3(5, 66, 0.24)).breathe(5.6, 0.17, x / 1920.0)
	_stage.add_child(light)
	_stage.add_child(face)
	_button(words, x, 663, 310, begin, featured)
	GlassUi.title(_stage, teaser, x, 737, 27, GlassUi.MUTED)
	# The painted window is also a large click target for its adjacent button.
	face.mouse_filter = Control.MOUSE_FILTER_STOP
	face.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	face.gui_input.connect(
		func(event: InputEvent) -> void:
			var click := event as InputEventMouseButton
			if click != null and click.button_index == MOUSE_BUTTON_LEFT and not click.pressed:
				begin.call()
	)
	face.mouse_entered.connect(light.set_boost.bind(0.35))
	face.mouse_exited.connect(light.set_boost.bind(0.0))


func _button(words: String, x: int, y: int, width: int, press: Callable, lit := false) -> void:
	Framing.action(_stage, words, Vector2(x - width * 0.5, y), width, press, lit)


func _earlier(mode: String = Trial.STAMPED) -> void:
	comparing = true
	_page()
	GlassUi.title(_stage, "Earlier shops", 960, 181, 58)
	GlassUi.title(_stage, "The hand-me-down", 960, 287, 38, AMBER)
	GlassUi.title(_stage, "Spend all 15 gold on a level. Can you still win?", 960, 342, 27)
	_button("Play turn 5", 797, 402, 276, chosen.emit.bind(Trial.STAMPED, Opening.FORMATION, false))
	_button(
		"Other opponent", 1123, 402, 276, chosen.emit.bind(Trial.STAMPED, Opening.FORMATION, true)
	)
	GlassUi.title(_stage, "The third copy", 960, 509, 38, AMBER)
	var x := 631
	for key: String in EARLIER:
		_button(str(EARLIER[key][0]), x, 579, 296, _earlier.bind(key), key == mode)
		x += 329
	GlassUi.title(_stage, str(EARLIER[mode][1]), 960, 659, 27, MINT)
	_button("Turn 2  ·  One pair", 631, 730, 296, chosen.emit.bind(mode, 2, false))
	_button("Turn 4  ·  Two pairs", 960, 730, 296, chosen.emit.bind(mode, 4, false))
	_button("Full game", 1289, 730, 296, chosen.emit.bind(mode, 1, false))
	_button("Back to Practice", 960, 837, 330, practice)
	GlassUi.vignette(_stage)
