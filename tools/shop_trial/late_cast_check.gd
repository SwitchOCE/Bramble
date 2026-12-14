extends "res://tools/shop_trial/market_cast_check.gd"
## Aim all three later spells on the real table. Carry the Log over a
## fighter, trade places after the Chorus and lose both neighbours to Toll.

const Late := preload("res://src/table/late_spells.gd")


func _run() -> void:
	GameSettings.set_drop_by_middle(false, false)
	GameSettings.set_muted(true, false)
	_flow.content = Trial.content_for(Trial.SHIFT, true)
	_flow.game_seed = 100
	_flow.session = _flow.content.new_session(_flow.game_seed)
	Trial.install(_flow.session, Trial.SHIFT, true)
	_me = _flow.human()
	_start(_flow)
	_me.gold = 18
	_me.tier = 5
	_me.shop_units.assign(
		[&"gate-warden", &"sweetbriar", &"heath-adder", &"flying-ace", &"territorial"]
	)
	_me.shop_spells[1] = Late.DAWN_CHORUS
	_put(&"territorial", 0)
	_put(&"husk-sentry", 1)
	_put(&"wheat-raider", 4)
	_put(&"old-stump", 5)
	_put(&"bitter-toad", 6)
	_flow.session.recruit.refresh_auras(_me)
	await _cast(Late.NURSE_LOG, "slot", 2)
	assert(Late.LOG_MARK in _me.slots[2].keywords)
	_miss(Late.NURSE_LOG, "slot", 2)
	await _cast(Late.NURSE_LOG, "board", 1, "nursery")
	assert(_last_mark == "Plant" and Late.LOG_MARK in _me.slots[1].keywords)
	_miss(Late.NURSE_LOG, "board", 1)
	_miss(Late.DAWN_CHORUS, "board", 1)
	_miss(Late.DAWN_CHORUS, "board", 6)
	_me.shop_spells[1] = Late.HEDGE_TOLL
	_drag(_center("board", 4), _center("board", 0))
	_screen.settle()
	var offer_at := _offer(Late.DAWN_CHORUS)
	_move(offer_at)
	_button(offer_at, true)
	_move(_center("board", 0))
	assert((_screen._board._drop_preview as GlassText).words == "1 singer")
	_move(Vector2.ZERO)
	_button(Vector2.ZERO, false)
	assert(_screen._board._drop_preview == null)
	_drag(_center("board", 0), _center("board", 4))
	_screen.settle()
	await _cast(Late.DAWN_CHORUS, "board", 4, "singers")
	assert(_last_mark == "2 singers")
	_miss(Late.DAWN_CHORUS, "board", 5)
	_drag(_center("board", 4), _center("board", 0))
	_screen.settle()
	assert(Late.singers(_me, _flow.session.geometry.back) == [_me.board[5].uid])
	_miss(Late.DAWN_CHORUS, "board", 0)
	_move(Vector2.ZERO)
	await _frames(12)
	await _capture("bells")
	_me.shop_spells[1] = FirstSpells.FALLOW
	_miss(Late.HEDGE_TOLL, "shop", 0)
	# A changed neighbour invalidates the entire purchase, even with the same centre.
	for side: int in [1, 3]:
		var offer := _offer(Late.HEDGE_TOLL)
		var target := _center("shop", 2)
		_move(offer)
		_button(offer, true)
		_move(target)
		var original := _me.shop_units[side]
		_me.shop_units[side] = &"hornet-queen"
		var before := _me.view()
		_button(target, false)
		assert(_me.view() == before)
		_me.shop_units[side] = original
	await _cast(Late.HEDGE_TOLL, "shop", 2, "toll")
	assert(_me.hand[0].def.id == &"heath-adder")
	assert(_me.heap(Late.Compost.HEAP).size() == 2)
	for i: int in [1, 2, 3]:
		assert(_me.shop_units[i] == PlayerState.NO_CARD)
	await _triple_reward()
	await close_match(_game)
	print("PASS later shop casts, expired targets, carrier swaps and both Toll neighbours.")
	get_tree().quit()


func _triple_reward() -> void:
	# Finish the pair made with the Adder taken by Toll. Inspecting a reward
	# must tell you how to claim it without playing it on the first click.
	_put(&"heath-adder", 2)
	_me.gold = 3
	_me.shop_units[0] = &"heath-adder"
	_game._show_recruit("")
	_screen.settle()
	_drag(_center("shop", 0), _center("board", 0))
	_screen.settle()
	await _frames(12)
	assert(_me.hand[0].golden and _me.hand[1].def.id == UnitLibrary.TRIPLE_REWARD_ID)
	var reward := _center("hand", 1)
	_move(reward)
	_click(reward)
	await _frames(10)
	assert(_screen.state.hand[1].text == "Drag onto the board to Discover a tier 6 unit.")
	assert(_screen._tips.tip.visible and not _screen.is_discovering())
	await _capture("reward")
	_drag(_center("hand", 1), _center("board", 0))
	_screen.settle()
	await _frames(6)
	assert(_screen.is_discovering() and _me.discover_options.size() == 3)
