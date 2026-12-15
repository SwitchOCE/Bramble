class_name L1ShopWall
extends Control
## The side towers hold spells and actions. The price rail joins them beneath the offers.
var tier: int
var spells: Array


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_add_spell_lights()


func _draw() -> void:
	var action := L1Layout.rect("shop.tablet")
	var spell := action
	spell.position.x = L1Layout.stage_size().x - action.end.x
	var rail := Vector2(
		L1Layout.stage_size().x / 2.0,
		L1Layout.number("shop.price.y") + L1Layout.number("shop.price.d") / 2.0
	)
	L1Room.band(self, Rect2(rail - Vector2(510, 12), Vector2(1020, 24)))
	L1Room.fillet(self, rail, 535)
	for tower: Rect2 in [spell, action]:
		L1Room.band(self, tower)
		L1Room.rose(self, tower.get_center(), 59.0)


## A spell's tier light, behind its disc: an inner and an outer circle, breathing as the arches do.
func _add_spell_lights() -> void:
	var additive: float = L1Layout.number("light.shop.additive")
	var period: float = L1Layout.number("light.shop.breathe.period")
	for i: int in spells.size():
		if not spells[i] is Dictionary:
			continue
		var offer: Dictionary = spells[i]
		var spell_tier: int = GlassPieces.as_int(offer.get("tier", 1))
		var tint: Color = L1Layout.shop_tint(spell_tier)
		var disc: Rect2 = L1Layout.rect("shop.spell")
		disc.position.y += i * L1Layout.number("shop.spell.step")
		var light: L1Light = L1Light.make(
			L1Light.Shape.CIRCLE, disc, Color(tint, 1.0), "SpellLight_%d" % i
		)
		light.show_behind_parent = true
		light.glow(
			Vector3(
				L1Layout.number("light.spell.near.grow"),
				L1Layout.number("light.spell.near.blur"),
				L1Layout.number("light.spell.near.share") * tint.a
			),
			Vector3(
				L1Layout.number("light.spell.far.grow"),
				L1Layout.number("light.spell.far.blur"),
				L1Layout.number("light.spell.far.share") * tint.a
			)
		)
		var depth: float = L1Layout.shop_breath(spell_tier)
		var phase: float = (i + 0.5) * L1Layout.number("light.shop.breathe.phase_step")
		light.blend(additive).breathe(period, depth, phase)
		add_child(light)
