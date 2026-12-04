extends Node
## The phone tool's probe (tools/phone/README.md). tools/phone/phone adds it as an autoload to the
## test build it exports, and to nothing else: the shipped presets leave tools/ out.
##
## It only reads. It never sends input and never changes a node: the game on the phone is driven
## through the touch screen alone. It tells the tool outside what a player could see:
##   - a log line, "phone-probe: screen <name>", each time the screen showing changes;
##   - on request, one JSON file with the screen, the display, the recruit state, every pointer
##     target, every control that takes a press, every piece of text and every keyword symbol on
##     a card, with their places.
## A request is a file, user://phone_probe_ask, holding an id; the answer is
## user://phone_probe_answer.json with that id. Places are in the viewport's own pixels (the
## 1920 x 1080 stage); `display` says how the viewport sits in the window.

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


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			print(PREFIX + "app paused")
		NOTIFICATION_APPLICATION_RESUMED:
			print(PREFIX + "app resumed")
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			print(PREFIX + "app focus out")
		NOTIFICATION_APPLICATION_FOCUS_IN:
			print(PREFIX + "app focus in")
		NOTIFICATION_WM_GO_BACK_REQUEST:
			print(PREFIX + "back request")
		NOTIFICATION_WM_SIZE_CHANGED:
			print(PREFIX + "size " + JSON.stringify(_display()))


# ---- which screen ----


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


func _game() -> GameController:
	var main: Node = get_tree().current_scene
	if main == null:
		return null
	var showing: Variant = main.get("screen")
	if showing is GameController:
		var game: GameController = showing
		return game
	return null


# ---- the answer ----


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
		"detail": {"shown": false},
		"slots": [],
		"controls": [],
		"texts": [],
		"marks": [],
	}
	var game: GameController = _game()
	if game != null:
		out["game"] = _game_state(game)
		var shown: GlassScreen = _glass_screen(game)
		if shown != null:
			out["targets"] = _targets(shown)
			out["detail"] = _detail(shown)
		if game.phase == GameController.Phase.RECRUIT and game.recruit != null:
			out["slots"] = _slots(game.recruit)
	out["cog"] = _cog()
	var controls: Array[Dictionary] = []
	var texts: Array[Dictionary] = []
	var marks: Array[Dictionary] = []
	_walk(get_tree().root, controls, texts, marks)
	out["controls"] = controls
	out["texts"] = texts
	out["marks"] = marks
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
		"touchscreen": DisplayServer.is_touchscreen_available(),
		"display_server": DisplayServer.get_name(),
		"os": OS.get_name(),
		"model": OS.get_model_name(),
	}


## What the recruit screen is showing, as its own view state has it.
func _game_state(game: GameController) -> Dictionary:
	var out: Dictionary = {
		"phase": GameController.Phase.keys()[game.phase],
		"round": game.flow.session.round_number if game.flow != null else 0,
		"human_alive": game.flow.human_alive() if game.flow != null else false,
		"skip_shown": game.fight != null and game.fight.show_skip,
	}
	var recruit: RecruitScreen = game.recruit
	if recruit == null:
		return out
	var state: Dictionary = recruit.state
	for key: String in [
		"turn", "gold", "tier", "health", "upgrade_cost", "refresh_cost", "frozen", "hand_limit"
	]:
		out[key] = state.get(key)
	out["message"] = str(state.get("message", ""))
	out["shop_units"] = _cards(state.get("shop_units", []))
	out["shop_spells"] = _cards(state.get("shop_spells", []))
	out["hand"] = _cards(state.get("hand", []))
	out["board"] = _cards(state.get("board", []))
	out["legal_actions"] = state.get("legal_actions", [])
	out["recruit_choice"] = state.get("recruit_choice", {})
	var discover: Variant = state.get("discover")
	out["discover"] = discover is Dictionary
	out["shown"] = recruit.shown_count()
	out["holding"] = recruit.is_holding()
	out["aiming"] = recruit.is_aiming()
	out["discovering"] = recruit.is_discovering()
	return out


## Cards as a short list: null for an empty place, else what names and prices the card.
func _cards(raw: Variant) -> Array:
	var out: Array = []
	if not raw is Array:
		return out
	var list: Array = raw
	for value: Variant in list:
		if not value is Dictionary:
			out.append(null)
			continue
		var card: Dictionary = value
		if card.is_empty():
			out.append(null)
			continue
		var short: Dictionary = {}
		for key: String in [
			"id", "name", "uid", "price", "cost", "spell", "tier", "golden", "target_kind"
		]:
			if card.has(key):
				short[key] = card[key]
		out.append(short)
	return out


## The recruit or fight screen showing now, whichever takes the pointer.
func _glass_screen(game: GameController) -> GlassScreen:
	if game.recruit != null and game.recruit.is_visible_in_tree():
		return game.recruit
	if game.fight != null and game.fight.is_visible_in_tree():
		return game.fight
	return null


## Every pointer target of a screen (GlassScreen._targets) that is on screen: where it is, a point
## inside it, and what it is.
func _targets(screen: GlassScreen) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for target: Dictionary in screen._targets:
		var node: Control = target.get("node")
		if node == null or not is_instance_valid(node) or not node.is_visible_in_tree():
			continue
		var poly: PackedVector2Array = target["poly"]
		var xf: Transform2D = node.get_global_transform_with_canvas()
		var spell: GlassSpell = node as GlassSpell
		var disc: bool = spell != null and (spell.hand_disc or spell.shop_disc)
		var box: Rect2 = Rect2(xf * Vector2.ZERO, Vector2.ZERO)
		var middle: Vector2 = Vector2.ZERO
		if disc or poly.is_empty():
			box = xf * Rect2(Vector2.ZERO, node.size)
			middle = xf * (node.size / 2.0)
		else:
			box = Rect2(xf * poly[0], Vector2.ZERO)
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
			"node": node.name,
		}
		if target.has("card"):
			var card: Dictionary = target["card"]
			entry["card"] = str(card.get("id", ""))
			entry["uid"] = card.get("uid", -1)
			entry["name"] = str(card.get("name", ""))
		out.append(entry)
	return out


## The card detail (the hover detail on a PC): whether it is showing, and where.
func _detail(screen: GlassScreen) -> Dictionary:
	var tip: Control = screen._tips.tip if screen._tips != null else null
	if tip == null or not is_instance_valid(tip) or not tip.is_visible_in_tree():
		return {"shown": false}
	var xf: Transform2D = tip.get_global_transform_with_canvas()
	var box: Rect2 = xf * Rect2(Vector2.ZERO, tip.size)
	for child: Node in tip.get_children():
		var part: Control = child as Control
		if part != null and part.visible:
			box = box.merge(
				part.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, part.size)
			)
	return {"shown": true, "rect": _rect(box)}


## The settings cog, which reads the pointer itself and so is not in `controls`: {} when hidden.
func _cog() -> Dictionary:
	var main: Node = get_tree().current_scene
	var value: Variant = main.get("cog") if main != null else null
	if not value is SettingsCog:
		return {}
	var cog: SettingsCog = value
	if not cog.is_visible_in_tree():
		return {}
	var rect: Rect2 = cog.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, cog.size)
	var middle: Vector2 = rect.get_center()
	return {"rect": _rect(rect), "at": [middle.x, middle.y]}


## The seven board slots, whether a unit stands there or not.
func _slots(recruit: RecruitScreen) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if recruit._stage == null:
		return out
	var xf: Transform2D = recruit._stage.get_global_transform_with_canvas()
	var box: Vector2 = recruit.card_box()
	for i: int in GlassScreen.BOARD_SLOTS:
		var rect: Rect2 = xf * Rect2(recruit.slot_xy(i), box)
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


## Every control that takes a press, and every piece of text, that is on screen.
func _walk(
	node: Node, controls: Array[Dictionary], texts: Array[Dictionary], marks: Array[Dictionary]
) -> void:
	var item: CanvasItem = node as CanvasItem
	if item != null and not item.visible:
		return
	var control: Control = node as Control
	if control != null:
		var xf: Transform2D = control.get_global_transform_with_canvas()
		var rect: Rect2 = xf * Rect2(Vector2.ZERO, control.size)
		var scale: float = xf.get_scale().y
		if control.mouse_filter == Control.MOUSE_FILTER_STOP:
			(
				controls
				. append(
					{
						"name": control.name,
						"class": _class_of(control),
						"path": str(control.get_path()),
						"rect": _rect(rect),
						"alpha": _alpha(control),
					}
				)
			)
		_text_of(control, rect, scale, texts)
		if control is KeywordMark:
			var symbol: KeywordMark = control
			if symbol.compact and not symbol.coin:
				marks.append({"words": symbol.words, "rect": _rect(rect), "alpha": _alpha(control)})
	for child: Node in node.get_children():
		_walk(child, controls, texts, marks)


func _text_of(control: Control, rect: Rect2, scale: float, texts: Array[Dictionary]) -> void:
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
	elif control is RichTextLabel:
		var rich: RichTextLabel = control
		words = rich.get_parsed_text()
		px = rich.get_theme_font_size("normal_font_size")
	elif control is GoldCoin:
		var coin: GoldCoin = control
		words = str(coin.amount)
		# as GoldCoin._draw sizes its number
		px = coin.diameter * 0.62
	elif control is KeywordMark:
		var mark: KeywordMark = control
		# a mark on a card is a symbol with at most a number; in a detail it carries its words
		if mark.compact:
			words = mark.number
			px = maxf(KeywordStyle.NUMBER_MIN_PX, mark.diameter * KeywordStyle.NUMBER_PER_SIDE)
		elif not mark.coin:
			words = mark.words
			px = mark._word_px
	elif control is GlassCard:
		var card: GlassCard = control
		words = "%d / %d" % [card.attack, card.health]
		px = L1Layout.number("card.stat.font_px") * card.card_height / L1Layout.number("card.h")
	if words.strip_edges().is_empty():
		return
	(
		texts
		. append(
			{
				"words": words.left(60),
				"px": px * scale,
				"class": _class_of(control),
				"path": str(control.get_path()),
				"rect": _rect(rect),
				"alpha": _alpha(control),
			}
		)
	)


## A node's script class when it has one, else its engine class.
func _class_of(node: Node) -> String:
	var script: Script = node.get_script()
	if script != null and script.get_global_name() != &"":
		return str(script.get_global_name())
	return node.get_class()


## How opaque a control is drawn, through its parents.
func _alpha(control: Control) -> float:
	var alpha: float = 1.0
	var walk: Node = control
	while walk is CanvasItem:
		var item: CanvasItem = walk
		alpha *= item.modulate.a
		walk = walk.get_parent()
	return alpha * control.self_modulate.a


func _rect(rect: Rect2) -> Array:
	return [rect.position.x, rect.position.y, rect.size.x, rect.size.y]
