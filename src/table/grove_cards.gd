extends RefCounted
## In the practice shop, a Hedge protects two places. Seed can fill an empty
## Compost in time for the same death's Root, leaving Molt for the next death.

const CARDS := [
	{
		"id": "the-old-hedge",
		"effects": [{"mechanic": "thorn_grove_hedge"}],
		"text": "The units in front of this have Root 1.",
	},
	{
		"id": "wheat-raider",
		"keywords": ["locust_molt", "thorn_seed"],
		"text": "Molt.\nSeed.",
		"golden_text": "Molt.\nSeed (2 copies).",
	},
]


static func install(content: GameContent, replacements: UnitLibrary) -> void:
	content.registry.register(&"thorn_grove_hedge", Hedge.new())
	replacements.add_cards(CARDS, content.registry)


class Hedge:
	extends Mechanic

	func has_aura() -> bool:
		return true

	func aura_grants(
		view: AuraContext, source_slot: int, target_slot: int, _params: MechanicParams
	) -> Array[Dictionary]:
		if source_slot < 0 or not view.geometry.in_front_of(source_slot).has(target_slot):
			return []
		# Keep the existing priority, lowest cost and once-per-unit limit, even on a golden.
		return [{"mechanic": "thorn_root", "cost": 1}]
