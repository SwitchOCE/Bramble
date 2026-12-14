extends RefCounted
## The first fiddlehead in a resting field. The furrow crosses the foot of
## the disc, with the new roots visible only in the full window.

const ART := "trial-fallow-glass"
const WINDOW := """
<svg xmlns="http://www.w3.org/2000/svg" width="560" height="1000" viewBox="0 0 560 1000">
<defs>
 <linearGradient id="dawn" x2=".2" y2="1">
  <stop stop-color="#693d60"/><stop offset=".48" stop-color="#dc7671"/>
  <stop offset=".84" stop-color="#ffc465"/><stop offset="1" stop-color="#ffe0a0"/>
 </linearGradient>
 <linearGradient id="sun" x2="0" y2="1">
  <stop stop-color="#fff5c4"/><stop offset=".56" stop-color="#ffda83"/>
  <stop offset="1" stop-color="#dc7444"/>
 </linearGradient>
 <linearGradient id="curl" x2=".3" y2="1">
  <stop stop-color="#e0fa77"/><stop offset=".34" stop-color="#8cdb4e"/>
  <stop offset=".63" stop-color="#4eb94a"/><stop offset="1" stop-color="#197645"/>
 </linearGradient>
 <linearGradient id="earth" x2=".12" y2="1">
  <stop stop-color="#984028"/><stop offset=".36" stop-color="#6d3232"/>
  <stop offset="1" stop-color="#371e30"/>
 </linearGradient>
 <linearGradient id="root" x2=".2" y2="1">
  <stop stop-color="#d68c55"/><stop offset=".76" stop-color="#ffce86"/>
  <stop offset="1" stop-color="#ae5736"/>
 </linearGradient>
</defs>
<rect width="560" height="1000" fill="#392033"/>
<g stroke="#321e25" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">
 <path fill="url(#dawn)" d="M0 0H560V534H0Z"/>
 <path fill="#a14c53" d="M0 0H560L432 147 280 106 128 147Z"/>
 <path fill="#eb8761" d="M0 0L128 147 274 489 0 290ZM560 0L432 147 286 489 560 290Z"/>
 <path fill="#f7a364" d="M0 290L280 491 0 376ZM560 290L280 491 560 376Z"/>
 <path fill="#f6b872" d="M280 106L321 175 280 479 239 175Z"/>
 <path fill="#fdc97d" d="M80 282L152 274 280 491ZM480 282L408 242 280 491Z"/>
 <path fill="#bd5c5d" d="M0 253Q103 219 151 265L220 285Q137 307 0 295Z
 M560 222Q497 186 442 232L356 252Q409 266 560 262Z"/>
 <circle cx="280" cy="506" r="174" fill="url(#sun)"/>
 <path fill="#ce6846" d="M0 435Q91 409 224 518L321 555H0Z"/>
 <path fill="#995047" d="M560 418Q473 415 307 529L174 582H560Z"/>
 <path fill="#b56842" d="M0 493Q91 456 286 534L411 586 0 639Z"/>
 <path fill="#843d37" d="M560 476Q408 487 235 606L560 628Z"/>
 <path fill="#c27841" d="M0 584L108 519 242 563 359 532 433 520 560 556V682H0Z"/>
 <path fill="url(#earth)" d="M0 535L127 572 267 547 337 572 427 552 560 613V1000H0Z"/>
 <path fill="#923f30" d="M0 636L207 602 362 690 560 617V755L296 778 0 806Z"/>
 <path fill="#632b30" d="M0 766L165 720 292 730 438 680 560 736V839L218 916 0 863Z"/>
 <path fill="#4b2430" d="M0 799L169 838 255 801 416 769 560 861V1000H0Z"/>
 <path fill="#793739" d="M50 987L169 838 255 801 314 892 446 856 520 925V1000H50Z"/>
 <path fill="#d58749" d="M289 733Q350 746 395 706L372 740 446 759
 Q376 751 339 757L377 802 326 768 283 755Z"/>
 <path fill="#dc9254" d="M277 773Q230 759 198 795L118 778 181 807 146 856
 Q215 787 219 808L206 869 245 796 281 790Z"/>
 <path fill="url(#root)" d="M248 675C291 737 231 770 272 818Q305 862 255 925
 Q326 873 306 840L372 858 299 813C272 764 319 744 284 675Z"/>
 <path fill="#773229" d="M0 665L122 611 320 623 436 588 560 623V703
 L407 653Q245 748 119 670L0 720Z"/>
 <g stroke="#182c22" stroke-width="10">
  <path fill="url(#curl)" d="M240 601C253 530 210 475 230 419
  C254 347 346 340 376 402C404 462 335 512 297 467
  C275 441 298 412 321 420C341 428 332 449 316 444
  C326 464 363 435 339 410C319 386 274 402 269 443
  C265 477 301 528 286 601Z"/>
  <path fill="#378b3d" stroke-width="6" d="M286 601H251Q266 531 253 493
  L269 443C265 477 301 528 286 601Z"/>
  <path fill="#dff995" stroke="none" d="M239 447Q242 365 313 371L280 385 251 421Z"/>
  <path fill="#8ae347" d="M257 565Q157 555 128 424Q235 443 257 565Z"/>
  <path fill="#399c45" stroke-width="7" d="M257 565Q157 555 128 424L190 494Z"/>
  <path fill="#d8fa81" stroke="none" d="M144 433Q215 455 235 519L204 481Z"/>
  <path fill="#bbf373" d="M278 574Q301 495 427 492Q380 590 278 574Z"/>
  <path fill="#51ae40" stroke-width="7" d="M278 574L348 532 427 492Q380 590 278 574Z"/>
 </g>
 <path fill="#f8ffe9" stroke-width="4" d="M195 376L200 397 213 404 200 410 195 431
 190 410 177 404 190 397ZM409 418L414 433 425 438 414 443 409 459 404 443 393 438 404 433Z"/>
 <path fill="#a84e2e" d="M0 653L162 562 234 582 273 613 332 570 403 575 560 635
 407 653 310 661 166 624 119 670 0 720Z"/>
 <path fill="#cd7e3f" d="M0 653L162 562 234 582 166 624ZM273 613L332 570 403 575 370 612Z"/>
 <path fill="#803724" d="M166 624L234 582 273 613 310 661ZM370 612L403 575 560 635 407 653Z"/>
</g>
</svg>
"""


static func install(content: GameContent, id: StringName) -> void:
	var key := GlassPieces.ROOT + "art/%s.jpg" % ART
	if not GlassPieces._textures.has(key):
		var panel := Image.new()
		if panel.load_svg_from_string(WINDOW) != OK:
			push_error("Could not draw Fallow.")
			return
		panel.generate_mipmaps()
		GlassPieces._textures[key] = ImageTexture.create_from_image(panel)
	content._art[String(id)] = ART
