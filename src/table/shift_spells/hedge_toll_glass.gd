extends RefCounted
## One drop caught on each briar. A pale path winds between them and
## comes out of the gate towards the viewer in the full window.

const ART := "trial-hedge-toll-glass"
const HEDGE := """
<path fill="#13383a" d="M0 0H280V351Q169 401 191 592L87 751 0 794Z"/>
<path fill="#265952" d="M0 100L106 192 139 343 0 289ZM106 192L199 124 280 194 139 343Z"/>
<path fill="#427854" d="M0 289L139 343 47 418ZM139 343L280 194V275Z"/>
<path fill="#1b4a4c" d="M0 289L47 418 0 536ZM47 418L139 343 105 569 0 536Z"/>
<path fill="#328263" d="M0 536L105 569 0 661ZM0 661L89 691 0 794Z"/>
<path fill="#67374a" d="M0 220Q110 306 205 285L280 232V280L217 317
 157 320 85 352 108 314Z"/>
<path fill="#379169" d="M205 285Q82 262 66 136L124 182 118 144 174 214 178 182Z"/>
<path fill="#8ab65c" d="M205 285Q82 262 66 136L136 224Z"/>
<path fill="#16494a" d="M153 395Q52 363 31 313L91 323 90 299 137 324 132 300 190 329Z"/>
<path fill="#499d64" d="M31 313L138 355 153 395Q52 363 31 313Z"/>
<path fill="#3a2036" d="M0 805Q129 661 123 536L61 569 129 491
 Q132 434 174 388L103 385 195 357 280 292V398Q180 452 226 587
 L169 673 177 630Q135 744 0 805Z"/>
<path fill="url(#bark)" d="M0 739Q92 689 97 600L51 631 100 550
 Q88 439 183 360L164 306 213 341 280 307V365Q165 401 155 487
 L202 563 147 539Q142 685 0 739Z"/>
<path fill="#cc735d" stroke-width="5" d="M97 600L51 631 100 550 124 511Z
 M164 306L213 341 183 360Z"/>
<path fill="#ed9c78" stroke-width="6" d="M147 539L155 487 202 563Z"/>
<path fill="#9a4452" d="M97 488Q145 397 185 405L239 438 194 436
 Q190 470 166 481L172 436Q148 430 97 488Z"/>
<path fill="#ffb18c" stroke-width="5" d="M172 436H194Q190 470 166 481Z"/>
<path fill="url(#toll)" stroke-width="10" d="M167 472C163 497 122 520 122 552
 C122 611 213 609 213 552C213 522 177 505 167 472Z"/>
<path fill="#ff6952" stroke="none" d="M166 494L159 552 127 555Q127 533 166 494Z"/>
<path fill="#a3093c" stroke="none" d="M159 552L207 544Q215 578 174 591Z"/>
<path fill="#fff3bf" stroke="none" d="M139 552Q134 536 158 519L153 546Z"/>
<path fill="#3e8c55" d="M0 828Q125 715 129 616L65 669 72 633 18 712 11 672 0 709Z"/>
<path fill="#193f3c" d="M0 828Q125 715 129 616L56 744Z"/>
<path fill="#235b4a" d="M0 932Q91 802 198 793L160 786 233 705 172 724
 191 670Q64 719 0 932Z"/>
<path fill="#558854" d="M0 932Q64 719 191 670L152 740 92 792Z"/>
<path fill="#402339" d="M0 995L146 834 90 839 206 775 162 830
 212 853 140 861 77 1000H0Z"/>
"""
const WINDOW := """
<svg xmlns="http://www.w3.org/2000/svg" width="560" height="1000" viewBox="0 0 560 1000">
<defs>
 <linearGradient id="bark" x2=".7" y2=".45">
  <stop stop-color="#54213c"/><stop offset=".5" stop-color="#a4414e"/>
  <stop offset="1" stop-color="#69203a"/>
 </linearGradient>
 <linearGradient id="toll" x2=".38" y2="1">
  <stop stop-color="#ffb060"/><stop offset=".48" stop-color="#ff3036"/>
  <stop offset="1" stop-color="#d1083b"/>
 </linearGradient>
 <linearGradient id="sky" x2="0" y2="1">
  <stop stop-color="#48acc0"/><stop offset=".79" stop-color="#bffff1"/>
  <stop offset="1" stop-color="#fff8bd"/>
 </linearGradient>
</defs>
<rect width="560" height="1000" fill="#123039"/>
<g stroke="#1b1829" stroke-width="8" stroke-linejoin="round" stroke-linecap="round">
 <path fill="url(#sky)" d="M108 598L191 377 280 326 369 377 452 598Z"/>
 <path fill="#8ae0d8" stroke-width="5" d="M280 390V535L226 438ZM280 535L361 441 352 492Z"/>
 <path fill="#ffffce" stroke-width="5" d="M280 441L291 480 318 490 291 499 280 534
 269 499 242 490 269 480Z"/>
 <path fill="#67b8a3" d="M65 533Q193 506 308 577L438 608H65Z"/>
 <path fill="#398678" d="M502 529Q363 506 249 576L136 638H502Z"/>
 <path fill="#284b4a" d="M0 640L269 566 560 627V1000H0Z"/>
 <path fill="#366b59" d="M0 785L224 607 402 586 560 679 328 773Z"/>
 <path fill="#16383d" d="M0 917L294 732 560 824V1000H0Z"/>
 <path fill="#9edfc9" d="M277 564C206 596 330 606 286 644
 C244 680 181 719 273 801Q348 865 114 1000H410Q482 898 337 775
 C236 682 440 636 314 590L296 564Z"/>
 <path fill="#fff6c6" stroke-width="5" d="M277 564C206 596 330 606 286 644L344 629
 Q346 611 299 589L296 564Z"/>
 <path fill="#5db0a2" d="M235 742L304 723 337 775 273 801Z"/>
 <path fill="#558c80" d="M211 939L441 916 410 1000H114Z"/>
 %s<g transform="translate(560 0) scale(-1 1)">%s</g>
 <path fill="#7e3048" d="M280 100L333 203 280 313 227 203Z"/>
 <path fill="#df3042" d="M280 151L307 203 280 255 253 203Z"/>
 <path fill="#ffab75" stroke="none" d="M280 163L280 207 259 203Z"/>
 <path fill="#f19b72" d="M244 346L280 302 316 346 280 405Z"/>
 <path fill="#912947" stroke-width="5" d="M244 346H316L280 405Z"/>
</g>
</svg>
"""


static func install(content: GameContent, id: StringName) -> void:
	var key := GlassPieces.ROOT + "art/%s.jpg" % ART
	if not GlassPieces._textures.has(key):
		var panel := Image.new()
		if panel.load_svg_from_string(WINDOW % [HEDGE, HEDGE]) != OK:
			push_error("Could not draw Hedge Toll.")
			return
		panel.generate_mipmaps()
		GlassPieces._textures[key] = ImageTexture.create_from_image(panel)
	content._art[String(id)] = ART
