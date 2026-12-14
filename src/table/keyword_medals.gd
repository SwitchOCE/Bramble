extends RefCounted
## The live danger medals ride on the left lead. The printed keyword marks and
## their reminder targets stay at the foot of the card after a charge is spent.

const IDS := ["venomous", "windfury", "cleave", "badger_overrun"]
const NAMES: Array[String] = ["VenomGlass", "TwiceGlass", "CleaveGlass", "OverrunGlass"]
const GLASS := """
<svg xmlns="http://www.w3.org/2000/svg" width="144" height="144" viewBox="0 0 100 100">
<defs>
 <linearGradient id="rim" x2=".25" y2="1">
  <stop stop-color="#fff9de"/><stop offset=".25" stop-color="#e6ecdd"/>
  <stop offset=".62" stop-color="#779193"/><stop offset="1" stop-color="#cbd6cc"/>
 </linearGradient>
 <linearGradient id="ivory" x2=".2" y2="1">
  <stop stop-color="#fffef4"/><stop offset=".65" stop-color="#fff7d6"/>
  <stop offset="1" stop-color="#c8d1bd"/>
 </linearGradient>
 <linearGradient id="acid" x2=".3" y2="1">
  <stop stop-color="#f6ff98"/><stop offset=".36" stop-color="#bdff25"/>
  <stop offset=".72" stop-color="#8bce18"/><stop offset="1" stop-color="#438938"/>
 </linearGradient>
</defs>
<g stroke="#0a131b" stroke-width="6" stroke-linecap="round" stroke-linejoin="round">
%s
</g>
</svg>
"""
const VENOM := """
<circle fill="url(#rim)" cx="50" cy="50" r="47"/>
<circle fill="url(#acid)" stroke-width="3" cx="50" cy="50" r="39"/>
<path fill="#0f261b" stroke-width="4"
 d="M13 28Q50 34 87 28C86 53 70 77 50 80C30 77 14 53 13 28Z"/>
<path fill="url(#ivory)" stroke-width="4"
 d="M13 28Q50 34 87 28Q85 53 66 67L63 41H37L34 67Q15 53 13 28Z"/>
<path fill="#bfff22" stroke-width="4" d="M50 40Q79 76 50 80Q21 76 50 40Z"/>
<path fill="#faffbf" stroke="none" d="M49 53L48 68 42 70Q39 65 49 53Z"/>
<path fill="none" stroke="#faffcd" stroke-width="3" d="M28 21Q39 13 51 14"/>
"""
const TWICE := """
<path fill="url(#rim)" d="M28 5H83L96 18 88 71 72 95H17L4 82 12 29Z"/>
<path fill="#fa5951" stroke-width="3" d="M32 12H80L89 21 82 68 68 88H20L11 79 18 32Z"/>
<path fill="#62132c" stroke="none" d="M18 35L34 20H82L76 65 66 81H18Z"/>
<path fill="url(#ivory)" stroke-width="4"
 d="M15 76L33 27 57 21 34 74ZM43 79L66 26 85 24 65 73Z"/>
"""
const CLEAVE := """
<path fill="url(#rim)" d="M50 4L80 15 96 44 89 76 69 92H31L11 76 4 44 20 15Z"/>
<path fill="#ffb342" stroke-width="3" d="M50 11L75 20 89 45 83 72 66 85H34L17 72 11 45 25 20Z"/>
<path fill="#612713" stroke="none" d="M50 18L72 25 84 47 78 69 63 81H37L22 69 16 47 28 25Z"/>
<path fill="url(#ivory)" stroke-width="4"
 d="M11 36Q50 61 89 36L76 66 60 70 59 79H41L40 70 24 66Z"/>
<path fill="#fff6c1" stroke="none" d="M50 13L60 31 50 43 40 31Z"/>
"""
const OVERRUN := """
<path fill="url(#rim)" d="M17 9H63L96 40V60L63 91H17L4 78V22Z"/>
<path fill="#77d4ee" stroke-width="3" d="M20 16H60L89 43V57L60 84H20L11 75V25Z"/>
<path fill="#103b59" stroke="none" d="M18 24H59L84 47V53L59 77H18Z"/>
<path fill="url(#ivory)" stroke-width="4"
 d="M12 25H32L55 50 32 75H12L33 50ZM43 25H63L87 50 63 75H43L64 50Z"/>
"""

const PANES := [VENOM, TWICE, CLEAVE, OVERRUN]
# Allow for a neighbouring Guard's shoulder in the 12 px fight gap. A round
# medal can hang two pixels farther out than the square end of Overrun.
const LEFT := -4.0
const VENOM_LEFT := -6.0
const TOP := 66.0
const FOOT := 168.0
const SIDE := 36.0
const VENOM_SIDE := 44.0
const CROWDED_SIDE := 32.0
const GAP := 2.0
const LIVE := &"_grove_live_medals"
static var _textures: Dictionary[int, Texture2D] = {}


static func dress(card: GlassCard, data: Dictionary, enabled: bool) -> void:
	var live := 0
	if enabled:
		var keywords: Array = data.get("keywords", [])
		var spent: Array = data.get("spent", [])
		for i: int in IDS.size():
			if IDS[i] in keywords and IDS[i] not in spent:
				live |= 1 << i
	_place(card, live)


## Copy live cues from the source, including on an Alt preview.
static func hover(tips: GlassTips) -> void:
	if not is_instance_valid(tips.hot) or not tips.hot is GlassCard or not tips.tip.visible:
		return
	var face := tips.tip.get_node_or_null("Card") as GlassCard
	if face == null:
		return
	var live := CoreUtil.to_int(tips.hot.get_meta(LIVE, 0))
	if live != CoreUtil.to_int(face.get_meta(LIVE, 0)):
		_place(face, live)


static func _place(card: GlassCard, live: int) -> void:
	if live == 0 and not card.has_meta(LIVE):
		return
	card.set_meta(LIVE, live)
	var count := 0
	for i: int in IDS.size():
		if (live & (1 << i)) != 0:
			count += 1
	# Keep even the smallest of four at least as large as a printed keyword.
	var venom := live & 1
	var venom_side := CROWDED_SIDE if count == IDS.size() else VENOM_SIDE
	var space := FOOT - TOP - venom_side * venom - GAP * (count - 1)
	var other_side := minf(SIDE, space / maxi(1, count - venom))
	var k := card.size / L1CardFace.draw_size()
	var top := TOP
	for i: int in IDS.size():
		var pin := card.get_node_or_null(NAMES[i]) as TextureRect
		if (live & (1 << i)) == 0:
			if pin != null:
				pin.hide()
			continue
		if pin == null:
			pin = TextureRect.new()
			pin.name = NAMES[i]
			pin.texture = _texture(i)
			pin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pin.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pin.show_behind_parent = true
			card.add_child(pin)
			card.move_child(pin, card.get_node("Face").get_index() + 1)
		var side := venom_side if i == 0 else other_side
		var left := VENOM_LEFT if side == VENOM_SIDE else LEFT
		pin.size = Vector2.ONE * side * k
		pin.position = Vector2(left, top) * k
		pin.show()
		# Use the existing reminder with its current numbers and wording.
		for child: Node in card.get_children():
			var mark := child as KeywordMark
			if mark != null and mark.compact and mark.term.get("id") == IDS[i]:
				mark.emblem = pin
				break
		top += side + GAP


static func _texture(i: int) -> Texture2D:
	if not _textures.has(i):
		var image := Image.new()
		if image.load_svg_from_string(GLASS % PANES[i]) != OK:
			push_error("Could not draw the medal for %s." % IDS[i])
			return null
		image.generate_mipmaps()
		_textures[i] = ImageTexture.create_from_image(image)
	return _textures[i]
