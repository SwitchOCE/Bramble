extends RefCounted
## Two different leaves on a single stock, bound with gold at the join.
## The spell disc shows only the middle 380 pixels of this window.

const ART := "trial-graft-glass"
const WINDOW := """
<svg xmlns="http://www.w3.org/2000/svg" width="560" height="1000" viewBox="0 0 560 1000">
<defs>
 <radialGradient id="water">
  <stop stop-color="#457d7c"/><stop offset=".5" stop-color="#205063"/>
  <stop offset="1" stop-color="#201c3b"/>
 </radialGradient>
 <linearGradient id="gold" x2=".85" y2=".25">
  <stop stop-color="#e88138"/><stop offset=".54" stop-color="#fff5b6"/>
  <stop offset="1" stop-color="#ed9332"/>
 </linearGradient>
</defs>
<rect width="560" height="1000" fill="url(#water)"/>
<g stroke="#16192d" stroke-width="9" stroke-linejoin="round" stroke-linecap="round">
 <path fill="#363257" d="M0 0H560L480 174 280 309 80 174Z"/>
 <path fill="#454067" d="M0 64L80 174 112 322 0 427ZM560 64L480 174 448 322 560 427Z"/>
 <path fill="#305170" d="M80 174L280 309 170 384 112 322ZM480 174L280 309 390 384 448 322Z"/>
 <path fill="#39908f" d="M280 70L341 197 280 309 219 197Z"/>
 <path fill="#8ddabe" d="M280 136L305 197 280 245 255 197Z"/>
 <path fill="#306577" d="M0 427L112 322 280 500 0 600ZM560 427L448 322 280 500 560 600Z"/>
 <path fill="#393764" d="M0 600L280 500 113 780 0 845ZM560 600L280 500 447 780 560 845Z"/>
 <path fill="#4a496b" d="M0 600L166 609 113 780ZM560 600L394 609 447 780Z"/>
 <path fill="#285467" d="M0 1000L113 780 280 690 447 780 560 1000Z"/>
 <path fill="#277b7a" d="M280 690L349 793 280 925 211 793Z"/>
 <path fill="#88dfbd" d="M280 748L305 793 280 857 255 793Z"/>
 <circle cx="280" cy="500" r="183" fill="#183346"/>
 <circle cx="280" cy="500" r="165" stroke-width="5" stroke="#649e94" fill="none"/>
 <path fill="#235261" d="M280 337L361 485 280 647 199 485Z"/>
 <path fill="#ffdf88" d="M280 359L298 404 280 445 262 404Z"/>
 <path fill="#a9593a" d="M220 650Q259 606 240 540L201 471 258 494 285 544
 Q296 482 353 442L384 467 311 548Q289 605 333 651Z"/>
 <path fill="#e7ae55" d="M262 643L275 580 295 645Z"/>
 <path fill="#65cf80" d="M259 516Q142 535 132 380Q280 373 259 516Z"/>
 <path fill="#24835e" d="M259 516Q143 535 132 380L206 442Z"/>
 <path fill="#c4ef88" d="M132 380Q243 374 256 442L206 442Z"/>
 <path fill="#3da571" d="M192 493L206 442 259 516Q213 525 192 493Z"/>
 <path fill="#f38a45" d="M302 490Q292 370 429 373Q436 509 302 490Z"/>
 <path fill="#ffdc65" d="M302 490Q292 370 429 373L364 431Z"/>
 <path fill="#cf4540" d="M364 431L429 373Q434 457 380 480Z"/>
 <path fill="#ffb24d" d="M302 490L315 417 364 431Z"/>
 <path fill="#df7440" d="M240 544L212 530 158 545 195 576 247 568Z"/>
 <path fill="#99d871" d="M310 534L358 515 409 529 367 566 309 562Z"/>
 <path fill="url(#gold)" d="M231 520L327 547 321 576 238 546Z"/>
 <path fill="url(#gold)" d="M320 512L331 535 235 580 231 555Z"/>
 <path fill="url(#gold)" d="M243 574L315 551 316 577 243 600Z"/>
 <path fill="#fff1a0" stroke-width="6" d="M277 518L299 543 277 570 255 543Z"/>
</g>
</svg>
"""


static func install(content: GameContent, id: StringName) -> void:
	var key := GlassPieces.ROOT + "art/%s.jpg" % ART
	if not GlassPieces._textures.has(key):
		var panel := Image.new()
		if panel.load_svg_from_string(WINDOW) != OK:
			push_error("Could not draw Graft.")
			return
		panel.generate_mipmaps()
		GlassPieces._textures[key] = ImageTexture.create_from_image(panel)
	content._art[String(id)] = ART
