extends RefCounted
## One rose window per keepsake, shared by the choice and the small in-game badge.
## The outer stones are cut from the same pattern. Each object has its own leadwork.

const Keepsakes := preload("res://tools/shop_trial/grove_keepsakes.gd")
const PALETTES := {
	Keepsakes.RIBBON: ["#ffdcad", "#d86947", "#84354c", "#291834"],
	Keepsakes.HORN: ["#ffb45d", "#da4b2a", "#7e2038", "#40192f"],
	Keepsakes.SHELL: ["#8deed5", "#228da3", "#22517a", "#17264c"],
	Keepsakes.CREST: ["#f0acf5", "#9f51b4", "#643979", "#331d4d"],
	Keepsakes.STANDARD: ["#9cd8ff", "#346cc5", "#263e89", "#191c4a"],
}

const WINDOW := """
<svg xmlns="http://www.w3.org/2000/svg" width="640" height="640" viewBox="0 0 320 320">
<defs>
 <linearGradient id="gold" x1=".2" y1="0" x2=".78" y2="1">
  <stop stop-color="#fff0a5"/><stop offset=".39" stop-color="#f9b043"/>
  <stop offset=".75" stop-color="#c86a24"/><stop offset="1" stop-color="#ffd36d"/>
 </linearGradient>
 <linearGradient id="bone" x2=".4" y2="1">
  <stop stop-color="#fffde3"/><stop offset=".64" stop-color="#ffdb8a"/>
  <stop offset="1" stop-color="#d68733"/>
 </linearGradient>
 <radialGradient id="glass">
  <stop stop-color="%s"/><stop offset=".7" stop-color="%s"/><stop offset="1" stop-color="%s"/>
 </radialGradient>
</defs>
<g stroke="#171323" stroke-width="4" stroke-linejoin="round" stroke-linecap="round">
 <circle cx="160" cy="160" r="156" fill="url(#gold)" stroke-width="6"/>
 <circle cx="160" cy="160" r="146" fill="url(#glass)"/>
 %s
 <circle cx="160" cy="160" r="126" fill="none"/>
 <circle cx="160" cy="160" r="122" fill="none" stroke="#ecc075" stroke-width="2"/>
 %s
</g>
</svg>
"""
const STONE := """
<g transform="rotate(%d 160 160)">
 <path fill="%s" d="M160 14Q180 14 198 19L193 38 160 34Z"/>
 <path fill="%s" stroke-width="2" d="M160 34L181 56 160 72 140 56Z"/>
 <path fill="none" stroke-width="3" d="M160 72L160 160 191 47"/>
</g>
"""
const JEWEL := """
<g transform="rotate(%d 160 160)">
 <path fill="url(#gold)" stroke-width="3" d="M160 10L170 24 160 39 150 24Z"/>
 <path fill="#fffaad" stroke="none" d="M160 16L160 29 155 24Z"/>
</g>
"""
## An ivory call horn with copper fittings, a red cord and a flare of sound.
const CALL := """
<path fill="none" stroke-width="12" d="M80 159Q112 32 205 133"/>
<path fill="none" stroke="#eb8a2e" stroke-width="5" d="M80 159Q112 32 205 133"/>
<path fill="#ec5032" d="M92 128Q80 185 37 174L55 196 39 206Q97 217 107 142Z"/>
<path fill="#9e2033" d="M85 142Q89 174 53 187L69 198Q104 184 99 145Z"/>
<path fill="url(#bone)" stroke-width="6" d="M61 107Q69 183 113 186
 C158 190 182 146 154 96L263 139C245 244 154 284 96 227Q56 187 51 112Z"/>
<path fill="#bc6429" d="M62 174Q96 240 159 220T232 134L262 139
 C244 235 155 278 99 229Q76 209 62 174Z"/>
<path fill="#ffe58b" d="M164 121Q168 183 120 188Q182 196 192 132Z"/>
<path fill="#fff6be" stroke="none" d="M96 188Q162 215 192 156Q178 229 96 188Z"/>
<path fill="url(#gold)" d="M86 168Q71 181 63 202L80 220Q82 192 103 181Z"/>
<path fill="url(#gold)" d="M150 172L136 186Q161 210 155 252L184 245Q182 192 150 172Z"/>
<path fill="#e3312f" d="M162 192L178 204 169 224 155 209Z"/>
<path fill="url(#gold)" d="M38 111L64 97 73 111 45 124Z"/>
<path fill="#ffd55e" d="M53 137L76 123 82 137 55 150Z"/>
<path fill="url(#gold)" d="M151 75Q143 76 146 97Q169 145 248 164L274 145Z"/>
<ellipse cx="212" cy="109" rx="72" ry="25" transform="rotate(27 212 109)"
 fill="url(#gold)" stroke-width="6"/>
<ellipse cx="212" cy="109" rx="60" ry="15" transform="rotate(27 212 109)" fill="#4b1a30"/>
<path fill="#f48435" d="M183 97Q224 103 257 135Q222 121 183 97Z"/>
<path fill="#fff3b1" d="M220 74L223 33 241 39Z M244 83L268 49 279 66Z M260 99L294 86 298 103Z"/>
<path fill="#fff7cf" stroke-width="2" d="M117 57L122 73 137 78 122 82 117 98 112 82 97 78 112 73Z"/>
"""
## A second, jewel-bright wing case taking shape beneath the first one.
const CASE_HALF := """
<path fill="#c6f4d7" d="M131 107Q53 58 43 96Q43 170 114 207L145 163Z"/>
<path fill="#63cabc" d="M131 140L44 95 100 158 114 207Z"/>
<path fill="#bbeabb" d="M119 159L50 133Q51 176 103 215Z"/>
<path fill="none" stroke="#181d30" stroke-width="10" d="M141 79Q135 42 106 41"/>
<path fill="none" stroke="#ffda65" stroke-width="4" d="M141 79Q135 42 106 41"/>
<circle fill="url(#gold)" cx="104" cy="41" r="7"/>
<path fill="#178584" stroke-width="6" d="M154 98Q66 89 64 195Q63 218 81 250
 Q110 243 131 213Q154 181 154 98Z"/>
<path fill="#48e7bb" d="M149 104Q108 116 92 146T80 241Q109 202 149 104Z"/>
<path fill="#209592" d="M144 125L115 197 132 195 154 102Z"/>
<path fill="#b0f9d8" d="M142 112Q107 108 89 144L103 147Z"/>
<path fill="#3d547f" d="M125 186L99 210 83 245Q117 227 125 186Z"/>
<path fill="url(#gold)" d="M103 145L112 162 97 182 90 162Z"/>
"""
const SHELL_BODY := """
<path fill="#144957" stroke-width="6" d="M160 283Q73 213 114 119L160 97 206 119Q247 213 160 283Z"/>
<path fill="url(#gold)" d="M160 269Q104 197 151 119H169Q216 197 160 269Z"/>
<path fill="#b3ed80" d="M160 247L131 185 160 141 189 185Z"/>
<path fill="#fdf7a5" d="M160 225L151 182 160 157 169 182Z"/>
%s<g transform="translate(320 0) scale(-1 1)">%s</g>
<path fill="url(#gold)" stroke-width="6" d="M113 104Q117 62 160 62Q203 62 207 104L160 136Z"/>
<path fill="#169e89" d="M115 103L160 85 205 103 160 131Z"/>
<path fill="#daffb2" d="M160 57L177 86 160 112 143 86Z"/>
<path fill="#ffffcc" stroke-width="2"
 d="M225 145L231 163 248 168 231 173 225 191 219 173 202 168 219 163Z"/>
"""
## A mouse rampant, picked out in gold and ivory on an enamel shield.
const SHIELD := """
<path fill="#a01b46" d="M69 104L32 131 58 165 35 218 88 203 113 253 150 182Z"/>
<path fill="#df4a54" d="M70 152L36 214 73 200 94 153Z"/>
<path fill="#a01b46" d="M251 104L288 131 262 165 285 218 232 203 207 253 170 182Z"/>
<path fill="#df4a54" d="M250 152L284 214 247 200 226 153Z"/>
<path fill="url(#gold)" stroke-width="6" d="M160 49Q124 80 66 78
 Q54 223 160 286Q266 223 254 78Q196 80 160 49Z"/>
<path fill="#662652" d="M160 69Q119 94 80 92Q79 214 160 267Q241 214 240 92Q201 94 160 69Z"/>
<path fill="#9a3775" d="M160 69L160 261Q87 207 80 92Q128 92 160 69Z"/>
<path fill="#d34355" d="M160 83L174 100 160 117 146 100Z"/>
<path fill="none" stroke="#221525" stroke-width="16"
 d="M191 211Q134 245 111 197C97 161 125 154 121 174"/>
<path fill="none" stroke="#ffc858" stroke-width="8"
 d="M191 211Q134 245 111 197C97 161 125 154 121 174"/>
<path fill="url(#bone)" stroke-width="5" d="M141 175Q147 155 162 145L137 118Q172 102 196 130
 L223 147Q221 160 186 161L185 174 204 178 202 187 182 185 191 205
 L208 212 200 221 149 214Q126 206 141 175Z"/>
<path fill="#e38b35" d="M141 183Q141 206 171 198L165 211H141Q127 199 141 183Z"/>
<circle fill="url(#gold)" cx="142" cy="131" r="26" stroke-width="5"/>
<circle fill="#f68870" cx="142" cy="131" r="14"/>
<circle fill="#171323" cx="190" cy="138" r="3.5"/>
<circle fill="#171323" cx="220" cy="147" r="4"/>
<path fill="url(#gold)" d="M113 64L102 31 133 45 160 19 187 45 218 31 207 64 160 50Z"/>
<path fill="#f96e69" d="M160 22L173 41 160 59 147 41Z"/>
<path fill="#fff3a2" stroke-width="2" d="M90 72L95 85 109 90 95 95 90 108 85 95 71 90 85 85Z"/>
"""

## The white sapling on a scarlet swallowtail. One leaf falls beyond the hem.
const PENNANT := """
<path fill="url(#gold)" stroke-width="6" d="M105 51L121 53 94 270 74 257Z"/>
<path fill="#fff2a7" stroke="none" d="M88 191L96 192 82 251Z"/>
<path fill="#e33637" stroke-width="6" d="M196 66Q249 106 282 72L251 138 281 191
 Q230 174 195 205Q178 217 158 190Z"/>
<path fill="#8d1b44" d="M191 158L252 139 280 191Q237 171 195 205Q177 216 158 190Z"/>
<path fill="url(#gold)" d="M240 89Q265 88 282 72L251 138 281 191 263 187 237 139 264 95Z"/>
<path fill="#701734" d="M170 150Q153 185 168 200Q182 216 209 185L226 70Z"/>
<path fill="#e73939" stroke-width="6" d="M111 73C149 87 166 35 226 70L209 185
 C160 158 129 212 96 191Z"/>
<path fill="#b11944" d="M111 73L127 78 111 180 96 191Z M176 57L207 63 190 168 167 169Z"/>
<path fill="#fa6642" d="M127 78Q145 72 157 65L141 175 111 180Z"/>
<path fill="url(#gold)" d="M111 73C149 87 166 35 226 70L224 83
 C167 48 142 104 109 86Z M97 178C130 197 162 145 211 172L209 185
 C160 158 129 212 96 191Z"/>
<path fill="url(#bone)" d="M136 160Q151 154 151 137Q122 134 118 102Q144 101 154 119
 L156 112Q138 99 168 74Q189 95 167 113L166 123Q178 97 204 96Q200 127 166 137
 Q163 149 183 154L160 156 150 165 148 158Z"/>
<path fill="#ffd057" stroke-width="2" d="M167 83L162 111Q150 102 167 83Z
 M125 109L152 132Q133 130 125 109Z M197 103L170 132Q191 124 197 103Z"/>
<path fill="url(#gold)" d="M90 64L128 69 125 82 88 77Z M75 181L111 186 109 200 73 195Z"/>
<path fill="url(#gold)" stroke-width="5" d="M92 48L117 17 134 54 113 71Z"/>
<path fill="#bdf5ff" d="M107 49L116 34 121 51 113 60Z"/>
<path fill="#f05a31" d="M215 214Q208 248 173 242Q174 215 215 214Z"/>
<path fill="#ffcd5c" d="M215 214Q211 239 176 242L160 252Z"/>
<path fill="#fffbc0" stroke-width="2"
 d="M64 102L70 123 88 128 69 133 63 154 58 133 39 127 58 123Z"/>
"""

## Two folded black panes bound with a bright rivet.
const KNOT := """
<g stroke="#ffe39c" stroke-width="6" fill="#151124">
 <path d="M117 135L57 239L97 233L109 268L170 169Z"/>
 <path d="M203 135L263 239L223 233L211 268L150 169Z"/>
 <path d="M89 87Q159 3 231 87L197 142Q160 89 123 142Z"/>
 <path d="M89 87Q86 134 194 227L226 177Q117 70 89 87Z"/>
 <path d="M231 87Q234 134 126 227L94 177Q203 70 231 87Z"/>
</g>
<path stroke="none" fill="#61517b" d="M104 97L147 151L113 127Z M218 100L117 195L190 142Z"/>
<path stroke-width="5" fill="url(#gold)" d="M160 135L181 160L160 185L139 160Z"/>
<path stroke="none" fill="#b02341" d="M160 145L173 160L160 175L147 160Z"/>
"""

static var _cache: Dictionary[StringName, Texture2D] = {}


static func tint(id: StringName) -> Color:
	return Color.html(str(PALETTES[id][0]))


static func texture(id: StringName) -> Texture2D:
	if not _cache.has(id):
		var colours: Array = PALETTES[id]
		var rim := ""
		for i: int in 24:
			rim += STONE % [i * 15, colours[1 + i % 2], colours[2 + i % 2]]
		for i: int in 24:
			rim += JEWEL % (i * 15)
		var object := CALL
		if id == Keepsakes.RIBBON:
			object = KNOT
		elif id == Keepsakes.SHELL:
			object = SHELL_BODY % [CASE_HALF, CASE_HALF]
		elif id == Keepsakes.CREST:
			object = SHIELD
		elif id == Keepsakes.STANDARD:
			object = PENNANT
		var image := Image.new()
		var xml := WINDOW % [colours[0], colours[1], colours[3], rim, object]
		if image.load_svg_from_string(xml) != OK:
			push_error("Could not draw keepsake %s." % id)
			return null
		image.generate_mipmaps()
		_cache[id] = ImageTexture.create_from_image(image)
	return _cache[id]
