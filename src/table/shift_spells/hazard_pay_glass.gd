extends RefCounted
## The pay tumbles off a broken crossing. Three narrow, offset rims make
## a single stepped silhouette beside the round shop price.

const ART := "trial-hazard-pay-glass"
const COIN := """
<path fill="url(#edge)" d="M-100 0V32C-100 74 100 74 100 32V0Z"/>
<path fill="#ffe18a" stroke="none" d="M-73 14V48L-45 56V22ZM42 19V56L56 53V19Z"/>
<path stroke="#883317" stroke-width="5" d="M-77 21V49M-46 27V57M54 29V54M78 22V48"/>
<ellipse rx="100" ry="31" fill="url(#face)"/>
"""
const WINDOW := """
<svg xmlns="http://www.w3.org/2000/svg" width="560" height="1000" viewBox="0 0 560 1000">
<defs>
 <linearGradient id="dusk" x2=".1" y2="1">
  <stop stop-color="#371d47"/><stop offset=".45" stop-color="#8f2751"/>
  <stop offset=".8" stop-color="#d74f59"/><stop offset="1" stop-color="#fca96f"/>
 </linearGradient>
 <linearGradient id="gorge" x2="0" y2="1">
  <stop stop-color="#a74765"/><stop offset=".58" stop-color="#572150"/>
  <stop offset="1" stop-color="#332047"/>
 </linearGradient>
 <linearGradient id="edge" x2="1" y2=".06">
  <stop stop-color="#b65818"/><stop offset=".28" stop-color="#f9931d"/>
  <stop offset=".6" stop-color="#ffcc3f"/><stop offset="1" stop-color="#b85719"/>
 </linearGradient>
 <linearGradient id="face" x2=".36" y2="1">
  <stop stop-color="#fff7bd"/><stop offset=".44" stop-color="#ffec73"/>
  <stop offset="1" stop-color="#ffb52c"/>
 </linearGradient>
</defs>
<rect width="560" height="1000" fill="url(#gorge)"/>
<g stroke="#25142c" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">
 <path fill="url(#dusk)" d="M0 0H560V489H0Z"/>
 <path fill="#542349" d="M0 194L137 158 280 199 418 128 560 157V0H0Z"/>
 <path fill="#8d3156" d="M0 194L137 158 280 199 418 128 560 157 407 206 240 238Z"/>
 <path fill="#c0495c" d="M0 250L243 275 405 239 560 241 315 299 0 322Z"/>
 <path fill="#e67b69" d="M81 340L288 310 493 345 315 338Z"/>
 <path fill="#812c53" d="M0 306L111 281 212 365 295 391 413 328 560 279V489H0Z"/>
 <path fill="#5c2650" d="M0 305L142 380 227 447 336 445 460 377 560 415V481H0Z"/>
 <path fill="#432146" d="M0 431L177 469 281 565 414 446 560 413V688L280 647 0 691Z"/>
 <path fill="#502145" d="M0 512L124 533 208 657 313 716 465 538 560 568V773H0Z"/>
 <path fill="#9f4265" d="M0 638L170 674 266 745 381 700 560 666V813H0Z"/>
 <path fill="#ef826c" d="M259 738Q207 769 275 789Q338 805 158 913L203 1000H363
 Q296 925 364 854Q404 808 326 783Q256 763 288 735Z"/>
 <path fill="#ac4662" d="M158 913Q246 859 281 827L364 854Q296 925 363 1000H203Z"/>
 <path fill="#422247" d="M0 500L119 547 145 686 222 758 188 838 262 1000H0Z
 M560 482L467 533 432 657 330 755 410 774 387 859 326 1000H560Z"/>
 <path fill="#682849" d="M119 547L88 717 222 758 145 686ZM467 533L471 739 330 755 432 657Z"/>
 <path fill="#2c1e3e" d="M0 591L88 717 114 837 262 1000H0ZM560 530L471 739 448 805 326 1000H560Z"/>
 <path fill="#66313f" d="M28 559L48 280 78 268 109 305 89 561ZM450 531L468 275
 498 263 527 292 521 531Z"/>
 <path fill="#a64e46" d="M48 280L78 268 65 556 28 559ZM468 275L498 263 480 531 450 531Z"/>
 <path fill="#edac77" d="M31 320L112 330 111 352 29 342ZM457 307L535 300 536 323 457 331Z"/>
 <path fill="#b67051" d="M28 362L107 370 104 394 27 381ZM454 354L532 343 531 366 455 376Z"/>
 <path fill="#4e2739" d="M0 518L107 515 154 545 117 571 0 567ZM560 501L459 497 420 528
 467 560 560 551Z"/>
 <path fill="#a65149" d="M0 518L107 515 154 545 0 539ZM560 501L459 497 420 528 560 522Z"/>
 <g fill="#de9466" stroke-width="9">
  <path d="M0 310Q142 402 211 391L249 376 235 400 261 407 226 416 242 442 205 426
  Q144 437 0 350Z"/>
  <path d="M560 304Q412 388 345 381L313 370 328 391 300 400 328 407 314 434 351 418
  Q439 403 560 345Z"/>
 </g>
 <path fill="#f8c597" stroke-width="6" d="M13 362Q50 340 31 313Q68 336 51 383Z
 M78 392Q114 376 103 357Q132 365 113 410ZM151 421Q183 406 175 385Q206 398 186 429Z
 M366 416Q345 401 359 381Q391 393 397 410ZM427 400Q406 386 414 363Q441 363 459 388Z
 M492 375Q469 351 483 340Q509 341 522 361Z"/>
 <path fill="#fff2bf" stroke-width="5" d="M264 382L238 347 264 343 276 380Z
 M284 379L303 336 322 348 295 383ZM265 439L274 417 284 417 293 438Z"/>
 <g stroke-width="9">
  <g transform="translate(252 595) rotate(-6)">%s</g>
  <g transform="translate(285 539) rotate(5)">%s</g>
  <g transform="translate(254 486) rotate(-9)">%s
   <ellipse rx="72" ry="17" stroke="#b25b1c" stroke-width="6" fill="none"/>
   <path fill="#d77e22" stroke="none" d="M-44 0L0 -12 44 0 0 12Z"/>
  </g>
 </g>
</g>
</svg>
"""


static func install(content: GameContent, id: StringName) -> void:
	var key := GlassPieces.ROOT + "art/%s.jpg" % ART
	if not GlassPieces._textures.has(key):
		var panel := Image.new()
		if panel.load_svg_from_string(WINDOW % [COIN, COIN, COIN]) != OK:
			push_error("Could not draw Hazard Pay.")
			return
		panel.generate_mipmaps()
		GlassPieces._textures[key] = ImageTexture.create_from_image(panel)
	content._art[String(id)] = ART
