extends SceneTree
## Same natural turn-two pair as the desktop scene. Compare the next two fights.
## The pressure lines buy 1, 2 or as many units as possible each turn, strongest first.

const Trial := preload("res://tools/shop_trial/trial_recruit.gd")
const Buyer := preload("res://tools/shop_trial/buyer.gd")
const Compare := preload("res://tools/shop_trial/compare.gd")
const CHOICES: Array[String] = ["cast", "hold", "freeze", "pass", "sell"]
var content: GameContent


func _initialize() -> void:
	content = GameContent.load_default()
	for mode: String in [Trial.CONTROL, Trial.STAMPED]:
		for pressure: int in [1, 2, 5]:
			var arena := content.new_session(4)
			var results: Dictionary = {}
			for choice: String in CHOICES:
				results[choice] = _play(mode, choice, pressure)
			for choice: String in CHOICES:
				var a: Dictionary = results["freeze"]["board"]
				var b: Dictionary = results[choice]["board"]
				print(
					mode,
					" ",
					pressure,
					" ",
					choice,
					" health ",
					results[choice]["health"],
					" rewards ",
					results[choice]["rewards"],
					" freeze against this ",
					Compare.score(arena, a, b)
				)
	quit()


func _play(mode: String, choice: String, pressure: int) -> Dictionary:
	var game := content.new_session(4)
	Trial.install(game, mode)
	var me := game.player(0)
	var rival := game.player(1)
	var shopper := Buyer.new()
	var history: Array = []
	for turn: int in range(1, 4):
		game.round_number = turn
		for p: PlayerState in [me, rival]:
			game.recruit.start_turn(p, p.last_fight_report)
			p.last_fight_report = null
		if turn == 1:
			for slot: int in 2:
				_do(
					game,
					{"type": "buy", "index": me.shop_units.find(&"hedgerow-scout"), "slot": slot}
				)
			game.end_turn(0)
		elif turn == 2:
			assert(me.gold == 8 and me.shop_units[3] == &"hedgerow-scout")
			if choice in ["freeze", "pass"]:
				_do(game, {"type": "upgrade"})
				if choice == "freeze":
					_do(game, {"type": "freeze"})
				game.end_turn(0)
			else:
				_do(game, {"type": "buy", "index": 3})
				if choice == "sell":
					_do(game, {"type": "sell", "hand": 0})
					_do(game, {"type": "upgrade"})
				shopper.take_turn(game, me, Buyer.HOLD if choice == "hold" else Buyer.BOARD)
				history.append_array(CoreUtil.to_array(shopper.stats["rewards"]))
		else:
			if choice == "hold":
				_do(game, {"type": "upgrade"})
			if choice == "freeze":
				_do(game, {"type": "buy", "index": 3})
			shopper.take_turn(game, me, Buyer.LEVELS)
			history.append_array(CoreUtil.to_array(shopper.stats["rewards"]))
		_pressure(game, rival, pressure)
		game._fight(0, 1)
	return {"board": RecordState.fight_players(game)[0], "health": me.health, "rewards": history}


func _pressure(game: GameSession, player: PlayerState, count: int) -> void:
	var buyer := Buyer.new()
	buyer.game = game
	buyer.me = player
	buyer.line = Buyer.BOARD
	buyer.stats = {"bought": [], "rewards": []}
	buyer._settle()
	for i: int in count:
		if not buyer._buy_best():
			break
	game.end_turn(player.id)


func _do(game: GameSession, action: Dictionary) -> void:
	var result := game.act(0, action)
	assert(result.is_empty(), str(action) + result)
