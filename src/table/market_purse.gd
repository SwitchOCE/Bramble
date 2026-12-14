extends GlassBox
## A budget for the next shop. Read the same balance, income and savings as the
## table. No card rewards, simulated turn, shop draw or changes to the live buyer.

const Practice := preload("res://src/table/practice_flow.gd")
const GOLD := Color("ffdb91")
const IVORY := Color("f5ebd3")
const MINT := Color("b4f3d9")
const COPPER := Color("ffaf7d")
const PAD := 20.0

var _game: GameController
var _screen: RecruitScreen
var _flow: Practice
var _source := L1Layout.rect("right.gold").merge(L1Layout.rect("right.income"))
var _shown := -1
var _width := 0.0
var _y := 0.0


func _init(game: GameController) -> void:
	name = "GoldForecast"
	_game = game
	_screen = game.recruit
	_flow = game.flow as Practice
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_priority = 2
	z_index = 20
	use_css("stage", "#tip .txt")
	hide()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_DISABLED]:
		hide()


func _process(_delta: float) -> void:
	if not _source.has_point(_screen._pointer) or not _can_read():
		hide()
		return
	if _shown != _screen.shown_count():
		_shown = _screen.shown_count()
		_fill(forecast(_flow, _screen.state))
	show()


func _can_read() -> bool:
	return (
		_game.phase == GameController.Phase.RECRUIT
		and not _game.autoplay
		and _screen.is_visible_in_tree()
		and _screen._hover_allowed()
		and not _screen.show_leaderboard
		and not _screen.is_holding()
		and not _screen.is_aiming()
		and not _screen.is_discovering()
		and _screen._compost == null
		and not _screen._tips.tip.visible
		and not _screen._triple.active()
		and not _screen._motion.active()
		and _screen._counts.gold() == _screen.state.gold
		and _flow.keepsake_offers().is_empty()
	)


static func forecast(flow: Practice, state: Dictionary) -> Dictionary:
	var kept := CoreUtil.to_int(state.gold)
	var income := CoreUtil.to_int(state.next_turn_income)
	var budget := {"kept": kept, "income": income, "total": kept + income}
	if state.upgrade_cost == null:
		return budget
	var price := maxi(0, CoreUtil.to_int(state.upgrade_cost) - CoreUtil.to_int(state.tier_up_drop))
	budget["level"] = price
	# Paid refreshes reset at turn start. Quote the first one after levelling.
	var after := PlayerState.new()
	after.id = flow.human().id
	after.board = flow.human().board
	after.tier = CoreUtil.to_int(state.tier) + 1
	after.gold = maxi(0, kept + income - price)
	budget["tier"] = after.tier
	# Units of one tier share a price. Require an eligible definition, never predict a draw.
	var trial := flow.session.recruit as Practice.Trial
	var rules := flow.session.rules
	for card: UnitDef in flow.session.library.drawable_cards(false):
		if card.tier == after.tier and trial._shelf.weight_of(card.id) > 0:
			budget["refresh"] = rules.refresh_cost(after)
			budget["unit"] = rules.unit_price(after, card)
			break
	return budget


func _fill(budget: Dictionary) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_width = 0.0
	_y = 13.0
	_line("Next turn if you stop shopping now", 24, IVORY)
	_line(
		"%d kept + %d income = %d gold" % [budget.kept, budget.income, budget.total], 30, GOLD, true
	)
	_line("Before card rewards.", 22, GlassUi.MUTED)
	if budget.has("level"):
		_y += 10
		var price: int = budget.level
		var left: int = budget.total - price
		var balances: Array[GlassText] = [_cost("Level to tier %d" % budget.tier, price, left)]
		if budget.has("unit"):
			var both: int = budget.refresh + budget.unit
			balances.append(_cost("Then refresh and buy", both, left - both))
			var offer := "%d to refresh, %d for a tier %d unit if one appears."
			_line(offer % [budget.refresh, budget.unit, budget.tier], 22, GlassUi.MUTED)
		for balance: GlassText in balances:
			balance.position.x = PAD + _width - balance.size.x
	box_size = Vector2(_width + 2 * PAD, _y + 13)
	refresh()
	# Keep today's level and refresh prices in view beside tomorrow's.
	var tablet := L1Layout.rect("shop.tablet")
	position = Vector2(tablet.position.x - size.x - GlassPieces.number("stage.tip.gap"), 20)


func _cost(action: String, price: int, left: int) -> GlassText:
	var line := _line("%s  ·  %d gold" % [action, price], 25, IVORY)
	var words := "%d left" % left if left >= 0 else "%d short" % -left
	var balance := GlassUi.text_at(self, words, line.position, 25, MINT if left >= 0 else COPPER)
	balance.lining = true
	balance.refresh()
	_width = maxf(_width, line.size.x + 28 + balance.size.x)
	return balance


func _line(words: String, px: int, tint: Color, heading := false) -> GlassText:
	var label := GlassUi.text_at(self, words, Vector2(PAD, _y), px, tint)
	label.lining = true
	if not heading:
		label.family = "body"
		label.weight = 400
		label.stroke_width = 0
	label.refresh()
	_width = maxf(_width, label.size.x)
	_y += ceilf(label.size.y) + 2
	return label
