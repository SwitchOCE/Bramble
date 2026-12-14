extends Node
## The phone tool's probe (tools/phone/README.md). tools/phone/phone adds it as an autoload to the
## test build it exports, and to nothing else: the shipped presets leave tools/ out.
##
## It only reads. It never sends input and never changes a node: the game on the phone is driven
## through the touch screen alone. It tells the tool outside what a player could see:
##   - a log line, "phone-probe: screen <name>", each time the screen showing changes;
##   - on request, one JSON file: the screen, how the game's picture sits on the display, the buy
##     screen's state, what the tool may press (pointer targets, board slots, controls) and a
##     sample of the text on screen with its font size.
## A request is a file, user://phone_probe_ask, holding an id; the answer is
## user://phone_probe_answer.json with that id. Places are in the viewport's own pixels (the
## 1920 x 1080 stage); `display.final_transform` turns them into the phone's pixels.

const PREFIX: String = "phone-probe: "
const ASK: String = "user://phone_probe_ask"
const ANSWER: String = "user://phone_probe_answer.json"
const ANSWER_PART: String = "user://phone_probe_answer.part"

var _screen: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	print(PREFIX + "ready " + JSON.stringify(_display()))


func _process(_delta: float) -> void:
	var now: String = screen_name()
	if now != _screen:
		_screen = now
		print(PREFIX + "screen " + now)
	if FileAccess.file_exists(ASK):
		var id: String = FileAccess.get_file_as_string(ASK).strip_edges()
		DirAccess.remove_absolute(ASK)
		_answer(id)


## The screen a player is looking at: start, cards, pause, recruit (with :discover, :aim, :auras or
## :compost), past_boards, fight, fight_result, play_out, over, result; "none" before the game's
## main scene is up.
func screen_name() -> String:
	var main: Node = get_tree().current_scene
	var out: String = "none"
	if main == null:
		return out
	var showing: Variant = main.get("screen")
	if main.get("pause") != null:
		out = "pause"
	elif main.get("browser") != null:
		out = "cards"
	elif showing is StartScreen:
		out = "start"
	elif showing is ResultScreen:
		out = "result"
	elif showing is GameController:
		var game: GameController = showing
		out = _game_screen(game)
	return out


func _game_screen(game: GameController) -> String:
	var names: Dictionary = {
		GameController.Phase.RECRUIT: "recruit",
		GameController.Phase.PAST_BOARDS: "past_boards",
		GameController.Phase.FIGHT: "fight",
		GameController.Phase.AFTER_FIGHT: "fight_result",
		GameController.Phase.PLAY_OUT: "play_out",
		GameController.Phase.OVER: "over",
	}
	var out: String = str(names.get(game.phase, "none"))
	var recruit: RecruitScreen = game.recruit
	if out != "recruit" or recruit == null:
		return out
	if recruit._compost != null:
		out += ":compost"
	elif recruit._auras != null:
		out += ":auras"
	elif recruit.is_discovering():
		out += ":discover"
	elif recruit.is_aiming():
		out += ":aim"
	return out


func _answer(id: String) -> void:
	var out: Dictionary = {
		"id": id,
		"frame": Engine.get_process_frames(),
		"msec": Time.get_ticks_msec(),
		"fps": Engine.get_frames_per_second(),
		"screen": screen_name(),
		"display": _display(),
		"game": {},
		"targets": [],
		"slots": [],
	}
	var main: Node = get_tree().current_scene
	var showing: Variant = main.get("screen") if main != null else null
	if showing is GameController:
		var game: GameController = showing
		var recruit: RecruitScreen = game.recruit
		if recruit != null and recruit.is_visible_in_tree():
			out["game"] = _recruit_state(recruit)
			out["targets"] = _targets(recruit)
			out["slots"] = _slots(recruit)
	var controls: Array[Dictionary] = []
	var texts: Array[Dictionary] = []
	_walk(get_tree().root, get_tree().root.get_visible_rect(), controls, texts)
	out["controls"] = controls
	out["texts"] = texts
	var file: FileAccess = FileAccess.open(ANSWER_PART, FileAccess.WRITE)
	if file == null:
		print(PREFIX + "cannot write the answer: %d" % FileAccess.get_open_error())
		return
	file.store_string(JSON.stringify(out))
	file.close()
	# renamed into place, so the tool never reads half a file
	DirAccess.rename_absolute(ANSWER_PART, ANSWER)


## The window, the screen and how the game's viewport sits in the window.
func _display() -> Dictionary:
	var root: Window = get_tree().root
	var xf: Transform2D = root.get_final_transform()
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var cutouts: Array = []
	for cutout: Rect2 in DisplayServer.get_display_cutouts():
		cutouts.append(_rect(cutout))
	return {
		"window": [root.size.x, root.size.y],
		"screen": [DisplayServer.screen_get_size().x, DisplayServer.screen_get_size().y],
		"viewport": [root.get_visible_rect().size.x, root.get_visible_rect().size.y],
		"final_transform": [xf.x.x, xf.x.y, xf.y.x, xf.y.y, xf.origin.x, xf.origin.y],
		"dpi": DisplayServer.screen_get_dpi(),
		"scale": DisplayServer.screen_get_scale(),
		"safe_area": _rect(Rect2(safe)),
		"cutouts": cutouts,
		"orientation": DisplayServer.screen_get_orientation(),
	}


## What the buy screen is showing, as its own view state has it: enough to choose a touch and to
## see what it did.
func _recruit_state(recruit: RecruitScreen) -> Dictionary:
	var state: Dictionary = recruit.state
	var out: Dictionary = {"shown": recruit.shown_count()}
	for key: String in ["turn", "gold", "tier", "health", "upgrade_cost", "legal_actions"]:
		out[key] = state.get(key)
	var board: Array = []
	for value: Variant in state.get("board", []):
		var unit: Dictionary = value if value is Dictionary else {}
		var entry: Variant = null
		if not unit.is_empty():
			entry = {"id": unit.get("id"), "uid": unit.get("uid")}
		board.append(entry)
	out["board"] = board
	return out


## Every pointer target of the buy screen (GlassScreen._targets) that is on screen: where it is,
## a point inside it, and what it is.
func _targets(screen: GlassScreen) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for target: Dictionary in screen._targets:
		var node: Control = target.get("node")
		if node == null or not is_instance_valid(node) or not node.is_visible_in_tree():
			continue
		var xf: Transform2D = node.get_global_transform_with_canvas()
		var box: Rect2 = xf * Rect2(Vector2.ZERO, node.size)
		var middle: Vector2 = xf * (node.size / 2.0)
		var poly: PackedVector2Array = target["poly"]
		# a spell's disc takes the pointer by its circle; anything else by its outline
		if not node is GlassSpell and not poly.is_empty():
			box = Rect2(xf * poly[0], Vector2.ZERO)
			middle = Vector2.ZERO
			for point: Vector2 in poly:
				box = box.expand(xf * point)
				middle += xf * point
			middle /= poly.size()
		var entry: Dictionary = {
			"kind": str(target["kind"]),
			"index": target.get("index", -1),
			"id": str(target.get("id", "")),
			"rect": _rect(box),
			"at": [middle.x, middle.y],
		}
		if target.has("card"):
			var card: Dictionary = target["card"]
			entry["card"] = str(card.get("id", ""))
		out.append(entry)
	return out


## The seven board slots, whether a unit stands there or not.
func _slots(recruit: RecruitScreen) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var xf: Transform2D = recruit._stage.get_global_transform_with_canvas()
	for i: int in GlassScreen.BOARD_SLOTS:
		var rect: Rect2 = xf * Rect2(recruit.slot_xy(i), recruit.card_box())
		var middle: Vector2 = rect.get_center()
		(
			out
			. append(
				{
					"index": i,
					"rect": _rect(rect),
					"at": [middle.x, middle.y],
					"empty": recruit.node_for("board", i) == null,
				}
			)
		)
	return out


## Every control that takes a press, and a sample of the text: the text nodes whose font size is
## a plain field (GlassText, Label) and a card's attack and health, where any of it is inside the
## game's picture. Coin prices and keyword marks draw their own text and are left out.
func _walk(node: Node, view: Rect2, controls: Array[Dictionary], texts: Array[Dictionary]) -> void:
	var item: CanvasItem = node as CanvasItem
	if item != null and not item.visible:
		return
	var control: Control = node as Control
	if control != null:
		var xf: Transform2D = control.get_global_transform_with_canvas()
		var rect: Rect2 = xf * Rect2(Vector2.ZERO, control.size)
		if control.mouse_filter == Control.MOUSE_FILTER_STOP:
			controls.append({"name": control.name, "rect": _rect(rect)})
		var words: String = ""
		var px: float = 0.0
		if control is GlassText:
			var glass: GlassText = control
			words = glass.words
			px = glass.font_px
		elif control is Label:
			var label: Label = control
			words = label.text
			px = label.get_theme_font_size("font_size")
		elif control is GlassCard:
			var card: GlassCard = control
			words = "%d / %d" % [card.attack, card.health]
			px = L1Layout.number("card.stat.font_px") * card.card_height / L1Layout.number("card.h")
		if not words.strip_edges().is_empty() and view.intersects(rect):
			texts.append(
				{"words": words.left(40), "px": px * xf.get_scale().y, "rect": _rect(rect)}
			)
	for child: Node in node.get_children():
		_walk(child, view, controls, texts)


func _rect(rect: Rect2) -> Array:
	return [rect.position.x, rect.position.y, rect.size.x, rect.size.y]
