extends Node
## Second Shift's view only. Keep the original hover, sources, border targets and golden
## preview. Read its resolved terms (including granted amounts) once per new hover.

const LeafmouldPreview := preload("res://src/table/leafmould_preview.gd")
const ShopCast := preload("res://src/table/grove_shop_cast.gd")
const FirstSpells := preload("res://src/table/first_spells.gd")
const Spell := preload("res://src/table/shift_spells.gd")
const Glass := preload("res://src/table/shift_clarity_glass.gd")
const Grudge := preload("res://src/table/grove_grudge.gd")
const DiscoverFocus := preload("res://src/table/grove_discover_focus.gd")
const Inheritance := preload("res://src/table/inheritance.gd")
const PILE_ON := "When a neighbour attacks, strike its target first."
const COPY := {
	"mouse_hand_me_down": "On death, pass this unit’s own Attack to your nearest Mouse this fight.",
	"pigeon_guard_post": "This slot gives Guard. Enemies must attack Guards first.",
	"taunt": "Enemies must attack Guards first.",
	"renown": "Each point gives +1/+1 to the unit starting here and any reservist who steps in.",
	"locust_molt":
	(
		"Once per fight, return on death with printed Attack, printed effects and 1 Health. "
		+ "Immediately gain +2/+2 permanently."
	),
	"mouse_pile_on": PILE_ON + " N× per fight.",
}

var _screen: GlassScreen
var _layout: Control
var _words: Control


static func prepare(state: Dictionary, flow: GameFlow) -> void:
	var table: Dictionary = state["display"]
	for id: String in COPY:
		if table.has(id):
			table[id]["reminder"] = COPY[id]
	if table.has("mouse_pile_on"):
		table["mouse_pile_on"]["reminder_general"] = PILE_ON
	var player := flow.human()
	if state.has("discover") and flow.session.recruit.gain_waits(player):
		state.discover.prompt += "   ·   Your pick waits for space in your hand"
	Grudge.prepare(state, player, flow.session.geometry)
	_triple_rewards(state, flow)
	var limit := flow.session.rules.reserve_limit(player)
	var reserve := (
		"From hand, fill a slot left open by a friendly death. "
		+ "Guard post wins ties. Up to %d per fight." % limit
	)
	if table.has(Spell.RESERVE):
		table[Spell.RESERVE]["reminder"] = reserve
	if table.has(Spell.LOAN):
		table[Spell.LOAN]["reminder"] = "Next fight only. " + reserve
	# Ask the same question in the same order as FightArrivals. Units on the board
	# and cards in the waiting pile cannot answer a call.
	var count := 0
	for i: int in player.hand.size():
		var held := player.hand[i]
		if held.is_spell() or CombatUnit.from_unit(held, -1, 0).query(Mechanic.Q_RESERVE, 0) == 0:
			continue
		count += 1
		var card: Dictionary = state["hand"][i]
		card["shift_order"] = count
		card["shift_loan"] = Spell.loaned(held) and not held.has_mechanic(Spell.RESERVE)
		if count == 1 and limit > 0:
			state["shift_next"] = held.def.name
	state["shift_ready"] = mini(count, limit)
	for unit: Unit in player.board_units():
		var entry: Dictionary = state["board"][unit.slot]
		if unit.has_mechanic(&"mouse_hand_me_down"):
			_hand_me_down(entry, flow, unit)
		if Spell.loaned(unit) or unit.has_mechanic(Spell.RESERVE):
			entry["shift_deployed"] = true
			if count == 0 and flow.session.config.reserve_limit > 0:
				# The displaced unit keeps its own effects, never a slot or aura grant.
				var copy := CombatUnit.from_unit(unit, -1, 0)
				entry["shift_first"] = copy.query(Mechanic.Q_RESERVE, 0) != 0
				entry["shift_loan"] = not copy.has_mechanic(Spell.RESERVE)
	LeafmouldPreview.prepare(state, flow)


## The board marks and the reminder read one snapshot. Never project a start-of-fight
## buff, the order of deaths or who might survive to receive a second gift.
static func _hand_me_down(card: Dictionary, flow: GameFlow, giver: Unit) -> void:
	var gift := Inheritance.preview(flow, giver.slot, giver.slot)
	card["shift_gift"] = gift
	var own := FirstSpells.opening(giver).own_attack()
	if gift.is_empty():
		card["shift_inheritance"] = (
			"On death, pass this unit’s own Attack (%d) to your nearest Mouse this fight." % own
		)
		return
	var heirs: Array[int] = gift.heirs
	var extra: int = gift.attack - own
	var player := flow.human()
	var when := "this fight"
	var bells := PackedStringArray()
	var widow := ""
	# Attribute only effects on survivors, as in MouseRules.hand_me_down.
	# The gift, never this explanation, determines the amount and recipients.
	for friend: Unit in player.board_units():
		if friend == giver:
			continue
		for effect: BoundMechanic in friend.mechanics:
			match effect.id:
				&"mouse_bell_ringer":
					bells.append(friend.def.name)
				&"mouse_widow":
					if effect.params.num(&"heirs") >= heirs.size():
						widow = friend.def.name
				&"mouse_old_mother":
					if effect.params.num(&"limit") > 0:
						when = "permanently"
	var who := "the nearest Mouse gains"
	if heirs.size() > 1:
		who = "the %d nearest Mice each gain" % heirs.size()
		# Runner's printed shorthand describes the unmodified gift. Alt still shows it.
		card["text"] = str(card.text).replace("Hand-me-down to the nearest Mouse.", "Hand-me-down.")
	elif extra == 0:
		who = "the nearest Mouse (%s) gains" % player.board[heirs[0]].def.name
	var amount := "this unit’s own Attack (%d)" % own
	if extra > 0:
		amount = "%d Attack" % gift.attack
	if gift.has("times"):
		when += " from the first gift"
	var words := "If this dies now, %s %s %s." % [who, amount, when]
	if extra > 0 and not bells.is_empty():
		var source := bells[0] if bells.size() == 1 else "%d Bell-ringers" % bells.size()
		words += "\n%d from this unit + %d from %s." % [own, extra, source]
	if heirs.size() > 1 and not widow.is_empty():
		words += "\n%s shares the gift." % widow
	card["shift_inheritance"] = words


## The spell is stamped on formation. Give an ordinary third copy the
## timing note in its own hover, leaving prices and Alt's printed card alone.
static func _triple_rewards(state: Dictionary, flow: GameFlow) -> void:
	var marks: Array = RecruitDuplicates.marks(state).shop
	for i: int in marks.size():
		if marks[i] != RecruitDuplicates.Mark.TRIPLE:
			continue
		if not RecruitActions.allows(state, {"type": "buy", "spell": false, "index": i}):
			continue
		var offer: Dictionary = state.shop_units[i]
		var player := flow.human()
		var rules := flow.session.rules
		var tier := rules.triple_reward_tier(player)
		var notes := ["Triple now for a tier %d reward." % tier]
		if RecruitActions.allows(state, {"type": "upgrade"}):
			# A level leaves the occupied offer and the buyer's board in place.
			# Query the same rules at the next tier without touching the player.
			var after := PlayerState.new()
			after.id = player.id
			after.board = player.board
			after.tier = player.tier + 1
			after.gold = player.gold - CoreUtil.to_int(state.upgrade_cost)
			var next := rules.triple_reward_tier(after)
			var def := flow.session.library.get_card(StringName(str(offer.id)))
			if next != tier and after.gold >= rules.unit_price(after, def):
				notes.append("Tier %d if you level first." % next)
		var lines: Array = offer.reminders
		lines.append_array(notes)
		offer.shift_reward = notes


static func refresh(screen: RecruitScreen) -> void:
	var limit: int = screen.state.get("reserve_limit", 0)
	for target: Dictionary in screen._targets:
		if target["kind"] not in ["hand", "spell", "board"]:
			continue
		var node: Control = target["node"]
		var card: Dictionary = target["card"]
		var order: int = card.get("shift_order", 0)
		var spell: bool = card["id"] == Spell.ID
		var old := node.get_node_or_null("ShiftTab")
		if old != null:
			node.remove_child(old)
			old.queue_free()
		if order > 0 or spell:
			Glass.tab(node, order, order > limit, CoreUtil.to_bool(card.get("shift_loan", false)))
			if order > 0 and screen.state.get("hand_swaps", false):
				target["grip"] = (node.get_node("ShiftTab") as Control).get_rect()
	if limit > 0:
		Glass.count(screen, CoreUtil.to_int(screen.state["shift_ready"]), limit)


static func install(game: GameController) -> void:
	for screen: GlassScreen in [game.recruit, game.fight]:
		var watcher := new()
		watcher.name = "ShiftClarity"
		watcher._screen = screen
		watcher._layout = screen._tips.tip
		screen._stage.add_child(watcher)


func _process(_delta: float) -> void:
	if not _screen.is_visible_in_tree():
		return
	if _screen is RecruitScreen:
		_swap_tab(_screen as RecruitScreen)
	var tips := _screen._tips
	if _layout != tips.tip:
		_layout = tips.tip
		# A cancelled drag or a leaderboard redraw rebuilds the plate over the hand.
		if _screen is RecruitScreen:
			var limit: int = _screen.state.get("reserve_limit", 0)
			if limit > 0:
				var available := CoreUtil.to_int(_screen.state["shift_ready"])
				Glass.count(_screen as RecruitScreen, available, limit)
	if not tips.tip.visible or not is_instance_valid(tips.hot):
		return
	var pane := tips.tip.get_node_or_null("Words") as Control
	if not tips.details.is_empty():
		if tips.details[0].name == "ShiftDetails":
			return
	elif pane == null or pane == _words:
		return
	_words = pane
	for target: Dictionary in _screen._targets:
		if target["node"] == tips.hot:
			_present(tips, target)
			break


## RecruitBoard only adds a ghost for a valid hand swap. Let it own the tab's
## lifetime too. Never put a second "Reserve 1" beside the current hand order.
func _swap_tab(screen: RecruitScreen) -> void:
	var preview := screen._board._drop_preview
	if preview == null or not screen.state.has("legal_actions"):
		return
	var inside := Rect2(Vector2.ZERO, screen._stage.size).has_point(screen._pointer)
	var tab := preview.get_node_or_null("ShiftTab") as Control
	if tab != null:
		tab.visible = inside
		return
	var ghost := preview.get_node_or_null("SwapGhost") as Control
	if ghost == null or not inside:
		return
	var card: Dictionary = screen.state["board"][screen._board._preview_slot]
	if card.get("shift_first", false):
		Glass.first(ghost, str(card.name), CoreUtil.to_bool(card.shift_loan))


func _trade_first(terms: Dictionary, card: Dictionary) -> Dictionary:
	var screen := _screen as RecruitScreen
	if screen == null or not screen.is_aiming():
		return terms
	var input := screen._input as ShopCast
	if input == null:
		return terms
	var words := input.barter_warning(CoreUtil.to_int(card.uid))
	if words.is_empty():
		return terms
	var first := {"barter": {"name": "Barter", "words": "Barter", "reminder": words}}
	first.merge(terms)
	return first


func _present(tips: GlassTips, target: Dictionary) -> void:
	var terms := _terms(tips)
	var card: Dictionary = target.get("card", {}) if not tips._previewing else {}
	if _words != null and card.has("shift_reward"):
		_emphasise_reward(CoreUtil.to_array(card.shift_reward))
	var board: bool = target["kind"] == "board" and tips._icon_mark == null and not card.is_empty()
	# A Reserve reminder mentions the post to break a tie. That doesn't give this
	# card a post (or replace a Husk Sentry's own Guard).
	if terms.has("guard post") and not _post_marked(tips):
		terms.erase("guard post")
	elif terms.has("guard post"):
		terms.erase("guard")
	if board:
		terms = _trade_first(terms, card)
		var points: int = card.get("renown", 0)
		if points > 0:
			terms["renown"] = {
				"words": "Renown %d" % points,
				"reminder":
				(
					"+%d/+%d for the unit starting here and any reservist who steps in."
					% [points, points]
				),
			}
		# The next slot comes from a death, never from an empty starting position.
		var next: String = _screen.state.get("shift_next", "")
		if next != "":
			terms["next"] = {
				"name": "Reserve",
				"words": "Next in",
				"reminder": "%s steps in if this is the first slot a death leaves open." % next,
			}
	LeafmouldPreview.aim(_screen as RecruitScreen, card, terms)
	if terms.is_empty():
		return
	if target.kind == "discover" and DiscoverFocus.HOLLY in target.card.mechanics:
		# The printed +1 is a rate. Alt, triples and queued gains have no field preview.
		DiscoverFocus.describe(terms, card, _screen._display_table())
	if terms.has("hand-me-down") and card.has("shift_inheritance"):
		terms["hand-me-down"]["reminder"] = card.shift_inheritance
	if terms.has("reserve"):
		_reserve(CoreUtil.to_dict(terms["reserve"]), card)
		if card.has("shift_order"):
			var ordered := {"reserve": terms["reserve"]}
			ordered.merge(terms)
			terms = ordered
	var recruit := _screen is RecruitScreen
	var box := (
		Grudge.panel(
			terms, tips._golden_for(target) if tips._previewing else card, tips.keyword_width
		)
		if recruit
		else Glass.panel(terms.values(), KeywordStyle.PANE_W)
	)
	tips._drop_details()
	tips._keyword_parent().add_child(box)
	tips.details.append(box)
	if not recruit:
		tips._layout_details(target)


## Keep the two short reminders centred on their own lines in the normal
## pane. All other text, including the price, retains its original style.
func _emphasise_reward(notes: Array) -> void:
	for child: Node in _words.get_children():
		var line := child as GlassText
		if line == null or line.words not in notes:
			continue
		var height := line.size.y
		line.font_px = KeywordStyle.BODY_PX
		line.weight = 700
		line.colour = KeywordStyle.WORD
		line.refresh()
		line.position.y -= (line.size.y - height) * 0.5


func _post_marked(tips: GlassTips) -> bool:
	if tips._icon_mark != null:
		return tips._icon_mark.words == "Guard post"
	if _words != null:
		for child: Node in _words.find_children("*", "KeywordMark", true, false):
			if (child as KeywordMark).words == "Guard post":
				return true
	return false


func _reserve(term: Dictionary, card: Dictionary) -> void:
	var order: int = card.get("shift_order", 0)
	if order > 0:
		var limit: int = _screen.state.get("reserve_limit", 0)
		term["words"] = "Reserve %d" % order
		var when := "Next fight only. " if card.get("shift_loan", false) else ""
		if order > limit and limit > 0 and _screen.state.get("hand_swaps", false):
			term["reminder"] = (
				when + "Over the limit of %d. Drag onto a numbered Reserve to swap." % limit
			)
			return
		term["reminder"] = (
			when
			+ (
				"Over the current limit of %d. This unit stays in hand." % limit
				if order > limit
				else "Keep in hand to fill a slot left open by a friendly death. Guard post wins ties."
			)
		)
	elif card.get("shift_deployed", false):
		term["reminder"] = "Already deployed. Only units in hand can step in."


## Read each original header once. The cost coin is the only term with no header.
## Its discount and all other filled-in numbers already belong to the primary mark.
func _terms(tips: GlassTips) -> Dictionary:
	var out := {}
	for detail: GlassBox in tips.details:
		var mark := detail.get_child(0) as KeywordMark
		if mark == null and _words != null:
			for child: Node in _words.find_children("*", "KeywordMark", true, false):
				if (child as KeywordMark).coin:
					mark = child as KeywordMark
					break
		if mark == null:
			continue
		var key := CardTerms.key_of(str(mark.term.get("name", mark.words)))
		out[key] = mark.term.duplicate()
		if _screen is FightScreen:
			var id: String = mark.term.get("id", "")
			if COPY.has(id) and not CardTerms.has_n(str(COPY[id])):
				out[key]["reminder"] = COPY[id]
	return out
