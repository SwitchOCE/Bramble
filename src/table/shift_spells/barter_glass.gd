extends RefCounted
## The apple tips the scales. The pear rises clear of the shop price.
## The full window shows the striped awning and the fruit seller's counter.

const ART := "trial-barter-glass"
const STALL := """
<path fill="#103449" d="M0 0H280V147Q10 343 74 642H0Z"/>
<path fill="#11586a" d="M0 241L117 292 74 474 0 431Z"/>
<path fill="#298d8a" d="M0 431L74 474 92 578 0 642Z"/>
<path fill="#14465b" d="M0 642L92 578 150 655Z"/>
<path fill="#117078" d="M74 474L117 292 206 268Z"/>
<path fill="#176474" d="M117 292L206 268 280 312 280 136Z"/>
<path fill="#208985" d="M74 474Q94 346 206 268Z"/>
<path fill="#25586b" d="M0 431L74 474 39 383 0 357Z"/>
<path fill="#2eab90" d="M23 513L51 460 74 474 62 533 26 571Z"/>
<path fill="#60254a" d="M0 0H280V232H0Z"/>
<path fill="url(#awning)" d="M0 0L168 49 84 232H0Z"/>
<path fill="url(#canvas)" d="M168 49L250 0 216 232H84Z"/>
<path fill="#fbc47f" stroke="none" d="M113 211L235 24 181 181Z"/>
<path fill="#b6304b" d="M84 232V258Q21 318 -46 258V232Z"/>
<path fill="#e9995a" d="M84 232H216V258Q150 318 84 258Z"/>
<path fill="#1b4149" d="M0 740H280V1000H0Z"/>
<path fill="#236662" d="M0 759L114 808 280 759Z"/>
<path fill="#0d313f" d="M0 764L114 808 280 1000H0Z"/>
<path fill="#368177" d="M280 905Q137 900 87 791Q204 784 280 905Z"/>
<path fill="#91b659" d="M87 791Q204 784 280 905L189 840Z"/>
"""
const PAN := """
<path fill="url(#brass)" d="M-57 0Q-47 38 0 40Q47 38 57 0Z"/>
<path stroke="none" fill="#fff5b0" d="M-41 10L-21 14 -15 30Z"/>
<path fill="#c46328" stroke-width="5" d="M0 40L26 11 57 7Q38 40 0 40Z"/>
<path fill="#fff8be" stroke-width="7" d="M-61 -7H61L57 9H-57Z"/>
"""
const WINDOW := """
<svg xmlns="http://www.w3.org/2000/svg" width="560" height="1000" viewBox="0 0 560 1000">
<defs>
 <linearGradient id="awning" x2=".12" y2="1">
  <stop stop-color="#55244a"/><stop offset=".64" stop-color="#ae3055"/>
  <stop offset="1" stop-color="#db4752"/>
 </linearGradient>
 <linearGradient id="canvas" x2=".14" y2="1">
  <stop stop-color="#9a3850"/><stop offset="1" stop-color="#ffad62"/>
 </linearGradient>
 <linearGradient id="sea" x2=".27" y2="1">
  <stop stop-color="#21d1a5"/><stop offset=".48" stop-color="#0e7377"/>
  <stop offset="1" stop-color="#172044"/>
 </linearGradient>
 <linearGradient id="brass" x2="1" y2=".16">
  <stop stop-color="#e97c35"/><stop offset=".34" stop-color="#fff4a1"/>
  <stop offset=".66" stop-color="#ffc64b"/><stop offset="1" stop-color="#b64a26"/>
 </linearGradient>
 <linearGradient id="apple" x2=".4" y2="1">
  <stop stop-color="#ff9b88"/><stop offset=".49" stop-color="#ff314c"/>
  <stop offset="1" stop-color="#b50b48"/>
 </linearGradient>
 <linearGradient id="pear" x2=".64" y2="1">
  <stop stop-color="#fff79b"/><stop offset=".58" stop-color="#ffd22b"/>
  <stop offset="1" stop-color="#fb7a16"/>
 </linearGradient>
</defs>
<rect width="560" height="1000" fill="url(#sea)"/>
<g stroke="#171831" stroke-width="8" stroke-linejoin="round" stroke-linecap="round">
 %s<g transform="translate(560 0) scale(-1 1)">%s</g>
 <path fill="url(#awning)" d="M216 232L244 0H316L344 232Z"/>
 <path fill="#b6304b" d="M216 232H344V258Q280 318 216 258Z"/>
 <path fill="#7e3d47" d="M0 635H560V737H0Z"/>
 <path fill="#b46049" d="M0 684L135 635H240L184 706H0ZM560 684L425 635H320L376 706H560Z"/>
 <path fill="#d7784c" d="M0 706H560V740H0Z"/>
 <path fill="#ffc375" stroke="none" d="M0 711H560L486 722 220 719Z"/>
 <path fill="#953846" d="M0 740H560V762H0Z"/>
 <path fill="#a33c4e" d="M280 718L333 779 280 891 227 779Z"/>
 <path fill="#fba957" d="M280 761L303 787 280 846 257 787Z"/>
 <g stroke="#26172e" stroke-width="10">
  <path fill="url(#brass)" d="M280 345L303 379Q282 500 303 594L332 631H228L257 594
   Q278 500 257 379Z"/>
  <path stroke="none" fill="#fffac1" d="M276 428L284 432 284 570 262 601Z"/>
  <path fill="#ffda78" d="M258 585H302L299 601H261Z"/>
  <path fill="#b36028" stroke-width="5" d="M281 601L303 601 332 631H314Z"/>
  <path fill="url(#brass)" d="M228 628H332L344 652H216Z"/>
  <path stroke="#fff2a5" stroke-width="6" d="M233 638H300"/>
  <path fill="none" stroke-width="15"
   d="M124 573L159 441M208 431L239 573M314 517L345 383M391 380L430 517"/>
  <path fill="none" stroke="#ffe492" stroke-width="6"
   d="M124 573L159 441M208 431L239 573M314 517L345 383M391 380L430 517"/>
  <path fill="#ffcc51" d="M151 438L170 428 376 365 396 372 391 389 172 456 154 452Z"/>
  <path fill="#d88129" stroke="none" d="M161 447L386 377 385 387 175 451Z"/>
  <path fill="none" stroke="#fffbb4" stroke-width="6" d="M166 440L375 376"/>
  <circle cx="280" cy="408" r="29" fill="url(#brass)"/>
  <path fill="#ff4b50" stroke-width="6" d="M280 387L296 408 280 429 264 408Z"/>
  <path fill="#ffb172" stroke="none" d="M280 393L280 408 269 408Z"/>
  <path fill="none" stroke-width="11" d="M181 522Q186 495 175 478M371 461Q367 435 381 416"/>
  <path fill="#aeea53" stroke-width="7" d="M181 503Q179 478 203 471Q206 493 181 503Z"/>
  <path fill="url(#apple)" d="M181 514C150 490 130 524 144 559Q159 593 181 581
   Q203 593 220 555C234 522 215 489 181 514Z"/>
  <path stroke="none" fill="#cd0d4a" d="M145 548L188 555 219 529Q223 560 198 576L179 571Z"/>
  <path stroke="none" fill="#fff2c9" d="M150 541Q146 517 167 516L158 536Z"/>
  <path fill="#95da4d" stroke-width="7" d="M371 446Q353 442 352 418Q373 422 371 446Z"/>
  <path fill="url(#pear)" d="M366 445C348 447 357 466 343 479C319 504 340 531 372 531
   C408 531 422 501 400 477C383 459 387 441 366 445Z"/>
  <path stroke="none" fill="#ffa019" d="M349 514L382 496 389 472Q414 496 399 511L375 523Z"/>
  <path stroke="none" fill="#fffdd2" d="M345 505Q339 493 355 480L365 474 357 500Z"/>
  <g transform="translate(181 579)">%s</g>
  <g transform="translate(372 523)">%s</g>
 </g>
</g>
</svg>
"""


static func install(content: GameContent, id: StringName) -> void:
	var key := GlassPieces.ROOT + "art/%s.jpg" % ART
	if not GlassPieces._textures.has(key):
		var panel := Image.new()
		if panel.load_svg_from_string(WINDOW % [STALL, STALL, PAN, PAN]) != OK:
			push_error("Could not draw Barter.")
			return
		panel.generate_mipmaps()
		GlassPieces._textures[key] = ImageTexture.create_from_image(panel)
	content._art[String(id)] = ART
