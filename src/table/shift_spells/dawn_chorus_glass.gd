extends RefCounted
## Two swallows lift the yoke. Their companion tugs on the red bell rope.
## The disc contains all three birds, with the belfry and roofs beyond it.

const ART := "trial-dawn-chorus-glass"
const SWALLOW := """
<path fill="#203359" d="M151 482Q113 451 141 403Q155 430 198 432L211 460Z"/>
<path fill="#224b77" d="M168 469Q142 425 198 360Q181 410 214 433L197 469Z"/>
<path fill="#4e9cac" stroke-width="5" d="M198 360Q181 410 214 433L192 443 180 408Z"/>
<path fill="#172340" d="M101 507L148 482Q153 437 190 424Q199 386 233 410
 Q244 435 212 449Q194 495 156 499L115 547 133 504Z"/>
<path fill="#fff5cf" stroke-width="5" d="M156 499L201 435 218 442Q198 493 156 499Z"/>
<path fill="#f85e39" stroke-width="5" d="M201 435L236 419Q235 436 212 449Z"/>
<path fill="#ffb238" stroke-width="6" d="M230 408L254 398 236 421Z"/>
<circle cx="218" cy="414" r="5" fill="#ffefc3" stroke="none"/>
<path fill="#407691" stroke-width="5" d="M148 482L164 444 190 424 182 452Z"/>
"""
const WINDOW := """
<svg xmlns="http://www.w3.org/2000/svg" width="560" height="1000" viewBox="0 0 560 1000">
<defs>
 <linearGradient id="dawn" x2="0" y2="1">
  <stop stop-color="#5b3662"/><stop offset=".48" stop-color="#db5265"/>
  <stop offset=".87" stop-color="#ffc064"/><stop offset="1" stop-color="#ffdf95"/>
 </linearGradient>
 <linearGradient id="bell" x2="1" y2=".08">
  <stop stop-color="#cb5723"/><stop offset=".31" stop-color="#ffdf60"/>
  <stop offset=".49" stop-color="#fff9af"/><stop offset=".7" stop-color="#ffbd2e"/>
  <stop offset="1" stop-color="#cb4925"/>
 </linearGradient>
 <linearGradient id="slate" x2=".4" y2="1">
  <stop stop-color="#64416a"/><stop offset="1" stop-color="#27233f"/>
 </linearGradient>
</defs>
<rect width="560" height="1000" fill="#28213a"/>
<g stroke="#271b33" stroke-width="8" stroke-linecap="round" stroke-linejoin="round">
 <path fill="url(#dawn)" d="M0 0H560V760H0Z"/>
 <path fill="#a33c5b" d="M0 0H560L449 178 280 102 111 178Z"/>
 <path fill="#f26b4d" d="M0 255L111 178 280 527ZM560 255L449 178 280 527Z"/>
 <path fill="#ff9460" d="M0 255L280 527 0 394ZM560 255L280 527 560 394Z"/>
 <path fill="#ffc064" d="M0 394L280 527 0 491ZM560 394L280 527 560 491Z"/>
 <path fill="#ffad4e" d="M280 102L333 209 280 527 227 209Z"/>
 <path fill="#ef5452" d="M111 178L227 209 280 527ZM449 178L333 209 280 527Z"/>
 <path fill="#ffdc78" d="M280 162L302 209 280 322 258 209Z"/>
 <path fill="url(#slate)" d="M0 0H560V413Q535 222 280 101Q25 222 0 413Z"/>
 <path fill="#814055" d="M0 101Q128 28 280 16Q432 28 560 101V211
 Q420 86 280 61Q140 86 0 211Z"/>
 <path fill="#563152" d="M0 321Q56 184 280 80Q504 184 560 321V474
 Q518 252 280 131Q42 252 0 474Z"/>
 <path fill="#ca6246" d="M236 101L280 61 324 101 280 155Z"/>
 <circle cx="280" cy="526" r="223" fill="#ffb547"/>
 <circle cx="280" cy="526" r="199" fill="#fff0a5" stroke-width="6"/>
 <path fill="#ffd473" d="M0 520L280 543 560 520V713H0Z"/>
 <path fill="#eb8150" d="M0 573Q170 601 288 581T560 566V772H0Z"/>
 <path fill="#c3454d" d="M0 607L85 626 123 600 179 646 315 675 438 637
 492 602 560 618V787H0Z"/>
 <path fill="#813650" d="M0 710Q139 639 278 708Q422 641 560 685V850H0Z"/>
 <path fill="#da7854" d="M183 851V758L278 675 368 758V851Z"/>
 <path fill="#a6484b" d="M368 851V758L457 737V851Z"/>
 <path fill="#533150" d="M159 761L278 650 390 757 373 769 278 685 184 773Z"/>
 <path fill="#944454" d="M278 650L373 662 473 744 390 757Z"/>
 <path fill="#ffcf6b" d="M248 827V762Q278 714 308 762V827Z"/>
 <path fill="none" d="M278 741V827M248 784H308"/>
 <path fill="url(#slate)" d="M0 652L220 828 388 856 560 724V1000H0Z"/>
 <path fill="#352849" d="M0 760L267 875 560 793V1000H0Z"/>
 <path fill="#694062" d="M0 946L302 814 560 868V1000H0Z"/>
 <path fill="#24213b" d="M0 881L561 961V1000H0ZM560 668L454 756 495 752 404 838
 450 818 334 914 560 883ZM0 591L76 692 52 685 138 776 94 767 222 873 0 818Z"/>
 <g stroke="#17192f" stroke-width="9">
  <path fill="#bf2b37" d="M231 410Q280 356 329 410L316 421Q280 388 244 421Z"/>
  %s<g transform="translate(560 0) scale(-1 1)">%s</g>
  <path fill="none" stroke-width="17" d="M280 558Q324 590 320 616"/>
  <path fill="none" stroke="#fa3a32" stroke-width="8" d="M280 558Q324 590 320 616"/>
  <g transform="rotate(-10 280 492)">
   <circle cx="280" cy="411" r="21" fill="url(#bell)"/>
   <circle cx="280" cy="411" r="8" fill="#772c2f" stroke="none"/>
   <path fill="url(#bell)" stroke-width="11" d="M189 538Q218 518 221 476
   C227 404 333 404 339 476Q342 518 371 538L374 555H186Z"/>
   <path fill="#e98522" stroke-width="6" d="M220 489Q280 472 340 489L344 506
   Q280 491 216 506Z"/>
   <path fill="#fff8bd" stroke="none" d="M239 477Q239 443 270 440L251 473Z"/>
   <path fill="#ffcc40" stroke-width="7" d="M189 538Q280 512 371 538L374 555H186Z"/>
   <ellipse cx="280" cy="554" rx="94" ry="17" fill="#883425"/>
   <path fill="#ff9c29" d="M254 552Q280 543 306 552C306 600 254 600 254 552Z"/>
  </g>
  <path fill="#26355c" d="M265 629Q218 633 172 577Q167 614 199 642L146 631
  208 671 267 654Z"/>
  <path fill="#427b9f" stroke-width="5" d="M172 577Q218 633 265 629L220 643Z"/>
  <path fill="#182541" d="M210 661Q234 627 264 622Q276 589 306 612
  Q323 644 281 657L248 667 206 678 213 669 162 671Z"/>
  <path fill="#fff5cc" stroke-width="5" d="M213 669L270 636 305 630Q299 655 248 667Z"/>
  <path fill="#df403d" stroke-width="5" d="M270 636L302 617 305 630 286 647Z"/>
  <path fill="#f99c2e" stroke-width="6" d="M303 610L325 617 306 627Z"/>
  <circle cx="291" cy="617" r="5" fill="#fff6d3" stroke="none"/>
  <path fill="#203359" d="M247 661Q298 647 369 596Q342 671 247 661Z"/>
  <path fill="#468899" stroke-width="5" d="M247 661Q298 647 369 596L323 645Z"/>
 </g>
</g>
</svg>
"""


static func install(content: GameContent, id: StringName) -> void:
	var key := GlassPieces.ROOT + "art/%s.jpg" % ART
	if not GlassPieces._textures.has(key):
		var panel := Image.new()
		if panel.load_svg_from_string(WINDOW % [SWALLOW, SWALLOW]) != OK:
			push_error("Could not draw Dawn Chorus.")
			return
		panel.generate_mipmaps()
		GlassPieces._textures[key] = ImageTexture.create_from_image(panel)
	content._art[String(id)] = ART
