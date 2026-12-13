extends RefCounted
## A winged hourglass centred in the disc's 380 × 380 crop. The hover shows the full
## window. Rasterise once under a trial-only art key. No imported files are needed.

const ART := "trial-winged-glass"
const WING := """
<path fill="#47a8bb" d="M239 496Q188 452 132 447Q141 512 184 544L234 571Z"/>
<path fill="#b3e8e1" d="M229 507Q177 497 125 429Q125 504 219 540Z"/>
<path fill="url(#feather)" d="M225 473Q152 461 115 420Q123 489 221 510Z"/>
<path fill="#68bdcc" d="M226 531Q187 530 148 503Q164 548 222 559Z"/>
<path fill="#3e839d" d="M224 559Q198 557 174 545Q191 578 227 583Z"/>
<path fill="#f6f9da" d="M233 469L216 469Q145 444 115 420Q144 465 230 488Z"/>
"""
const WINDOW := """
<svg xmlns="http://www.w3.org/2000/svg" width="560" height="1000" viewBox="0 0 560 1000">
<defs>
 <radialGradient id="sky">
  <stop stop-color="#2cc29f"/><stop offset=".46" stop-color="#176880"/>
  <stop offset="1" stop-color="#131d45"/>
 </radialGradient>
 <linearGradient id="feather" x2=".8" y2="1">
  <stop stop-color="#fff8cf"/><stop offset=".6" stop-color="#ccfff0"/>
  <stop offset="1" stop-color="#63bbcd"/>
 </linearGradient>
 <linearGradient id="gold" x2=".85" y2=".24">
  <stop stop-color="#e07428"/><stop offset=".43" stop-color="#ffe896"/>
  <stop offset="1" stop-color="#e79131"/>
 </linearGradient>
</defs>
<rect width="560" height="1000" fill="url(#sky)"/>
<g stroke="#101934" stroke-width="8" stroke-linejoin="round" stroke-linecap="round">
 <path fill="#213367" d="M0 0H560L465 188 280 339 95 188Z"/>
 <path fill="#2a6091" d="M0 100L95 188 70 358 0 401ZM560 100L465 188 490 358 560 401Z"/>
 <path fill="#178788" d="M95 188L280 339 192 393 70 358ZM465 188L280 339 368 393 490 358Z"/>
 <path fill="#428c9d" d="M280 98L339 228 280 339 221 228Z"/>
 <path fill="#bee8be" d="M280 174L302 225 280 293 258 225Z"/>
 <path fill="#11647a" d="M0 401L70 358 280 510 0 610ZM560 401L490 358 280 510 560 610Z"/>
 <path fill="#202f62" d="M0 610L280 510 95 825 0 757ZM560 610L280 510 465 825 560 757Z"/>
 <path fill="#156e79" d="M0 610L280 510 129 689ZM560 610L280 510 431 689Z"/>
 <path fill="#234674" d="M0 1000L95 825 280 701 465 825 560 1000Z"/>
 <path fill="#348595" d="M280 675L339 795 280 908 221 795Z"/>
 <path fill="#afecd8" d="M280 727L303 793 280 838 257 793Z"/>
 <circle cx="280" cy="510" r="190" fill="none" stroke-width="12"/>
 <circle cx="280" cy="510" r="181" fill="none" stroke="#66bda9" stroke-width="5"/>
 <path fill="#16787e" d="M280 337L316 375 280 426 244 375Z"/>
 <path fill="#faf0ac" d="M280 346L290 373 280 395 270 373Z"/>
 <path fill="#226583" d="M280 685L316 645 280 594 244 645Z"/>
 <path fill="#faf0ac" d="M280 672L290 645 280 625 270 645Z"/>
 <g stroke-width="6">%s<g transform="translate(560 0) scale(-1 1)">%s</g></g>
 <path fill="url(#feather)" d="M218 418H342Q340 471 297 504V516Q340 549 342 602H218
 Q220 549 263 516V504Q220 471 218 418Z"/>
 <path fill="#e59937" stroke-width="5"
 d="M237 444Q282 460 323 444Q306 477 280 493Q254 477 237 444Z"/>
 <path fill="#ffdb70" stroke-width="5" d="M230 595Q248 572 280 562Q312 572 330 595Z"/>
 <path stroke="#ef9027" stroke-width="8" d="M280 496V539M280 552V555"/>
 <path fill="url(#gold)" d="M213 399H347L356 413 347 426H213L204 413Z
 M213 594H347L356 607 347 621H213L204 607Z"/>
 <path stroke="#fff3bd" stroke-width="4" d="M222 407H305M222 602H305"/>
</g>
</svg>
"""


static func install(content: GameContent, id: StringName) -> void:
	var key := GlassPieces.ROOT + "art/%s.jpg" % ART
	if not GlassPieces._textures.has(key):
		var panel := Image.new()
		if panel.load_svg_from_string(WINDOW % [WING, WING]) != OK:
			push_error("Could not draw Second Shift.")
			return
		panel.generate_mipmaps()
		GlassPieces._textures[key] = ImageTexture.create_from_image(panel)
	content._art[String(id)] = ART
