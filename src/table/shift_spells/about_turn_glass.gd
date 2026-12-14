extends RefCounted
## The cool and warm panes trade places above and below the two stats.
## Both curved ribbons fit inside the disc centred at (280, 510).

const ART := "trial-about-turn-glass"
const SIDE := """
<path fill="#31273f" d="M0 0H560V265L421 163 278 263 127 182 0 278Z"/>
<path fill="#81314c" d="M0 278L127 182 281 264 107 340 0 433Z"/>
<path fill="#394f77" d="M560 265L421 163 278 263 484 321 560 419Z"/>
<path fill="#ac4960" d="M127 182L189 118 282 98 276 262Z"/>
<path fill="#267189" d="M421 163L359 111 282 98 276 262Z"/>
<path fill="#47628a" d="M0 433Q108 239 280 238V295Q123 292 0 536Z"/>
<path fill="#398aa2" d="M56 348L127 286 196 300 116 365Z"/>
<path fill="#92334e" d="M560 419Q444 240 280 238V295Q449 291 560 526Z"/>
<path fill="#c65c66" d="M504 348L433 286 364 300 444 365Z"/>
<path fill="#563356" d="M282 98L350 215 280 306 213 215Z"/>
<path fill="#ddb877" d="M280 149L316 215 280 268 244 215Z"/>
<path fill="#fce1a0" stroke-width="5" d="M280 149L280 268 244 215Z"/>
<path fill="#4c2f54" d="M0 536L78 421 114 454 83 548Z"/>
<path fill="#b34b57" d="M42 478L78 421 114 454 83 486Z"/>
<path fill="url(#ribbon)" stroke-width="9"
 d="M164 438Q219 338 339 380L335 351 409 419 316 446 328 416Q251 381 164 438Z"/>
<path fill="#ffedb1" stroke="none" d="M200 389Q249 357 335 385L328 391Q266 368 200 389Z"/>
"""
const WINDOW := """
<svg xmlns="http://www.w3.org/2000/svg" width="560" height="1000" viewBox="0 0 560 1000">
<defs>
 <linearGradient id="ribbon" x2=".18" y2="1">
  <stop stop-color="#fff0a9"/><stop offset=".6" stop-color="#ffce63"/>
  <stop offset="1" stop-color="#e99537"/>
 </linearGradient>
 <linearGradient id="ice" x2="1" y2=".45">
  <stop stop-color="#294e78"/><stop offset=".35" stop-color="#164167"/>
  <stop offset=".8" stop-color="#142243"/><stop offset="1" stop-color="#50314c"/>
 </linearGradient>
 <linearGradient id="wine" x2="1" y2=".3">
  <stop stop-color="#331d3a"/><stop offset=".6" stop-color="#662444"/>
  <stop offset="1" stop-color="#8f3850"/>
 </linearGradient>
 <linearGradient id="ruby" x2=".2" y2="1">
  <stop stop-color="#ff956c"/><stop offset=".4" stop-color="#f64148"/>
  <stop offset="1" stop-color="#b50d3e"/>
 </linearGradient>
</defs>
<rect width="560" height="1000" fill="url(#wine)"/>
<g stroke="#20152c" stroke-width="8" stroke-linejoin="round" stroke-linecap="round">
 <path fill="url(#ice)" d="M0 0H280C521 304 42 725 280 1020H0Z"/>
 <path fill="#49223e" d="M0 349Q280 234 454 393L560 564V257L321 138Z"/>
 <path fill="#293059" d="M560 671Q280 786 106 627L0 456V763L239 882Z"/>
 <path fill="#15506c" d="M0 422L109 361 199 318 102 497 0 579Z"/>
 <path fill="#822c50" d="M560 598L451 659 361 702 458 523 560 441Z"/>
 %s<g transform="rotate(180 280 510)">%s</g>
 <g stroke-width="10">
  <path fill="#e1aa55" d="M134 546L182 501 205 524 156 570Z"/>
  <path fill="#e9ffff" d="M166 504L244 436 288 428 270 474 203 541Z"/>
  <path fill="#6ed0e5" stroke-width="6" d="M183 524L281 435 268 471 202 535Z"/>
  <path fill="#b4eef0" d="M136 479L157 477 230 547 229 569 207 567 136 500Z"/>
  <path fill="#fdd778" stroke-width="8" d="M122 558L142 538 163 559 142 579Z"/>
  <path fill="url(#ruby)" d="M354 463C319 421 259 462 284 510
  Q295 536 354 584Q418 535 427 503C441 450 382 429 354 463Z"/>
 </g>
 <path fill="#bd173e" stroke="none" d="M352 574L342 515 416 484Q426 513 352 574Z"/>
 <path fill="#ff7864" stroke="none" d="M352 574Q301 536 288 503L342 515Z"/>
 <path fill="none" stroke-width="4" stroke="#962639" d="M288 503L342 515 416 484M342 515L352 574"/>
 <path fill="#ffddae" stroke="none" d="M295 489Q297 451 335 461L317 472 310 489Z"/>
 <path fill="#ffad88" stroke="none" d="M358 475Q396 442 413 474L391 465Z"/>
</g>
</svg>
"""


static func install(content: GameContent, id: StringName) -> void:
	var key := GlassPieces.ROOT + "art/%s.jpg" % ART
	if not GlassPieces._textures.has(key):
		var panel := Image.new()
		if panel.load_svg_from_string(WINDOW % [SIDE, SIDE]) != OK:
			push_error("Could not draw About Turn.")
			return
		panel.generate_mipmaps()
		GlassPieces._textures[key] = ImageTexture.create_from_image(panel)
	content._art[String(id)] = ART
