extends GutTest
## The glass mock-ups' pieces in assets/glass load, and say where they came from.

const CardSheet: PackedScene = preload("res://src/glass/card_sheet.tscn")
## Every card.* layout key src/glass reads. A re-pull that drops one fails here. The stage.* and
## css/stage/* keys the recruit screen reads fail tests/screens/test_recruit_screen.gd instead.
const KEYS_USED: Array[String] = [
	"card.units.w",
	"card.units.h",
	"card.shadow.x",
	"card.shadow.y",
	"card.shadow.blur",
	"card.shadow.colour",
	"font.display.ascent",
	"font.display.descent",
	"font.display.line_gap",
	"font.body.ascent",
	"font.body.descent",
	"font.body.line_gap",
	"sheet.art",
	"sheet.numbers",
	"sheet.sizes",
	"sheet.page",
	"sheet.text",
	"sheet.muted",
	"sheet.padding",
	"sheet.row.gap",
	"sheet.row.padding",
	"sheet.row.colour",
	"sheet.row.radius",
]


func test_unit_art_is_null_for_a_unit_with_none() -> void:
	assert_null(GlassPieces.unit_art("locust", "no-such-unit"))


func test_card_mask_and_hit_shape_share_the_rose_window_outline() -> void:
	var box: Vector2 = GlassCard.card_size(220.0)
	var points: PackedVector2Array = L1CardFace.unit_outline(box)
	assert_eq(box, Vector2(130, 220))
	assert_eq(points.size(), 6)
	assert_eq(points[0], Vector2(65, 0))
	assert_almost_eq(points[1], Vector2(130, 37.53), Vector2.ONE * 0.02)
	assert_almost_eq(points[2], Vector2(130, 182.47), Vector2.ONE * 0.02)
	assert_eq(points[3], Vector2(65, 220))
	assert_almost_eq(points[4], Vector2(0, 182.47), Vector2.ONE * 0.02)
	assert_almost_eq(points[5], Vector2(0, 37.53), Vector2.ONE * 0.02)
	var mask: Image = L1CardFace.silhouette().get_image()
	assert_almost_eq(mask.get_width() / float(mask.get_height()), box.x / box.y, 0.001)
	assert_eq(mask.get_pixel(0, 0).a, 0.0, "the corners stay outside the foil and shadow mask")
	assert_eq(mask.get_pixel(mask.get_width() >> 1, mask.get_height() >> 1).a, 1.0)


func test_cards_share_fixed_stat_pane_positions() -> void:
	assert_eq(GlassCard.stat_disc("attack"), Vector3(35, 175, 20))
	assert_eq(GlassCard.stat_disc("health"), Vector3(95, 175, 20))


func test_only_numbered_cards_split_the_painting_from_the_stat_panes() -> void:
	var card := GlassCard.new()
	add_child_autofree(card)
	var numbered := card._face.material as ShaderMaterial
	assert_true(GlassPieces.as_bool(numbered.get_shader_parameter("numbered")))
	var design_size: Vector2 = numbered.get_shader_parameter("face_size")
	assert_eq(design_size, Vector2(130, 220))
	var thumbnail := L1CardFace.new()
	thumbnail.build(Vector2(68, 121), null)
	add_child_autofree(thumbnail)
	var plain := thumbnail.material as ShaderMaterial
	assert_false(GlassPieces.as_bool(plain.get_shader_parameter("numbered")))
	var drawn: Vector2 = plain.get_shader_parameter("face_size")
	var scale_to_size: float = plain.get_shader_parameter("face_scale")
	assert_almost_eq(drawn * scale_to_size, thumbnail.size, Vector2.ONE * 0.01)


func test_hand_stats_keep_double_digits_at_full_height() -> void:
	var hand := GlassCard.new()
	hand.card_height = 162.0
	hand.golden = true
	hand.set_numbers(99, 888)
	add_child_autofree(hand)
	assert_almost_eq(hand.size, Vector2(95.73, 162), Vector2.ONE * 0.01)
	assert_eq(hand._stat_font_size("9"), 25)
	assert_eq(hand._stat_font_size("99"), 25)
	assert_eq(hand._stat_font_size("888"), 20)
	assert_eq(hand._stat_font_size("111"), hand._stat_font_size("888"))
	var gilt := hand._face.material as ShaderMaterial
	assert_true(GlassPieces.as_bool(gilt.get_shader_parameter("gilded")))
	hand.golden = false
	assert_false(GlassPieces.as_bool(gilt.get_shader_parameter("gilded")))


func test_a_long_supply_wraps_inwards_above_the_stat_panes() -> void:
	for height: float in [162.0, 220.0, 400.0]:
		var pips := CardPips.make([{"kind": "supply", "total": 14, "left": 10}], height)
		add_child_autofree(pips)
		assert_eq(pips.get_child_count(), 14)
		var rects: Array[Rect2] = []
		for child: Control in pips.get_children():
			var box := child.get_rect()
			assert_lte(box.get_center().x, pips.size.x + 0.01)
			assert_lt(box.end.y, height * 142.0 / 220.0)
			for previous: Rect2 in rects:
				assert_false(box.intersects(previous))
			rects.append(box)


func test_art_window_uses_the_l1_inset_and_crop() -> void:
	assert_eq(L1Layout.number("card.lead.width"), 5.0)
	assert_eq(L1Layout.rect("card.art"), Rect2(28, 52, 504, 900))


func test_layout_has_every_key_used_and_says_where_each_came_from() -> void:
	for key: String in KEYS_USED:
		assert_true(GlassPieces.has_value(key), "layout.json has %s" % key)
	for key: String in GlassPieces.layout():
		var entry: Dictionary = GlassPieces.layout()[key]
		assert_ne(str(entry.get("from", "")), "", "%s names its source file" % key)
		assert_ne(str(entry.get("source", "")), "", "%s quotes its source" % key)


func test_layout_numbers_name_their_source() -> void:
	var entries: Dictionary = L1Layout.entries()
	var source: RegEx = RegEx.create_from_string("^(Rose Window$|buy-screen-l1\\.md §[0-9]+)")
	assert_false(entries.is_empty())
	for key: String in entries:
		var entry: Dictionary = entries[key]
		if key.ends_with("_colour"):
			assert_true(Color.html_is_valid(str(entry.get("value"))), "%s is a colour" % key)
		else:
			assert_true(entry.get("value") is float, "%s is numeric" % key)
		assert_not_null(source.search(str(entry.get("from", ""))), "%s names its source" % key)


func test_layout_values_match_the_rose_window_stat_template() -> void:
	assert_eq(L1Layout.number("card.stat.font_px"), 34.0)
	assert_eq(L1Layout.colour("card.stat.raised_colour"), Color("#aeffde"))
	assert_eq(L1Layout.colour("card.stat.lowered_colour"), Color("#ffb1a5"))
	assert_eq(L1Layout.number("card.stat.baseline_em"), 0.04)
	assert_eq(L1Layout.number("card.stat.rim") + L1Layout.number("card.stat.outline"), 4.0)
	assert_eq(GlassPieces.css_colour("0,0,0,.6"), Color(0, 0, 0, 0.6))


func test_layout_has_no_retired_shop_button_geometry_or_acorn_icon() -> void:
	for key: String in [
		"stage.recruit.button.w",
		"stage.recruit.button.gap",
		"stage.recruit.button.up",
		"stage.recruit.button.step",
		"stage.icon.gold"
	]:
		assert_false(GlassPieces.has_value(key), "%s has no runtime reader" % key)


func test_shop_up_renders_the_owner_selected_svg_through_the_icon_set() -> void:
	var svg: String = (
		'<svg viewBox="0 0 24 24"><path d="M3 9h12l-1.5-4h-9z"/>'
		+ '<path d="M3 9a2 2 0 0 0 4 0a2 2 0 0 0 4 0a2 2 0 0 0 4 0"/>'
		+ '<path d="M4.5 11v8M13.5 11v8M3 19h12"/>'
		+ '<path d="M20.5 19V7M18 9.5l2.5-2.5 2.5 2.5"/></svg>'
	)
	for px: int in [18, 24]:
		var tint: Color = Color("120e0b")
		var icon: Texture2D = GlassPieces.icon("shop_up", tint, px, 2.4)
		assert_same(icon, GlassPieces.svg_icon(svg, tint, px, 2.4), "the exact approved paths")
		assert_eq(icon.get_size(), Vector2.ONE * px, "a square stroked icon at either UI size")
		assert_false(icon.get_image().is_invisible(), "the SVG renders visible strokes")


func test_files_match_the_hashes_the_pull_recorded() -> void:
	var source: Dictionary = GlassPieces.source()
	var commit: String = source.get("mockups_commit", "")
	assert_eq(commit.length(), 40, "source.json names a full commit")
	var files: Dictionary = source.get("files", {})
	assert_gt(files.size(), 10, "source.json lists the pulled files")
	for rel: String in files:
		var path: String = GlassPieces.ROOT + rel
		assert_eq(FileAccess.get_sha256(path), str(files[rel]), "%s is as pulled" % rel)


func test_pull_does_not_ship_the_retired_card_assets() -> void:
	assert_false(FileAccess.file_exists(GlassPieces.ROOT + "card_data.json"))
	assert_false(DirAccess.dir_exists_absolute(GlassPieces.ROOT + "frames"))


func test_fonts_load() -> void:
	var display: Font = GlassPieces.display_font(900, true)
	var body: Font = GlassPieces.body_font()
	assert_gt(display.get_string_size("25", HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x, 0.0)
	assert_gt(body.get_string_size("Card", HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, 0.0)


func test_card_sheet_builds_six_cards_per_size() -> void:
	var sheet: Control = CardSheet.instantiate() as Control
	add_child_autofree(sheet)
	var cards: int = 0
	for child: Node in sheet.get_children():
		if child is GlassCard:
			cards += 1
	assert_eq(cards, 18, "6 tiers at 3 sizes")
	var tall: GlassCard = sheet.get_node("Card424_6") as GlassCard
	assert_eq(tall.size, Vector2(424.0 * 130.0 / 220.0, 424.0), "same proportions at every size")
	assert_eq([tall.attack, tall.health], [9, 99], "numbers from cards.html")
