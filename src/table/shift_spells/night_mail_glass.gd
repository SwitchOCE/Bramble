extends RefCounted
## Night Mail. The round shop window takes the middle of the sky at (280, 510).
## On hover the whole route appears, down to the light in the cottage window.

const ART := "trial-night-mail-glass"
const ARCH := """
<path fill="#27244c" d="M0 0H280V128Q65 252 65 486L0 565Z"/>
<path fill="#373263" d="M0 267L106 195 129 273 65 486 0 565Z"/>
<path fill="#53447b" d="M0 92L106 195 0 267ZM106 195L214 103 280 128 129 273Z"/>
<path fill="#293566" d="M0 430L54 476 88 498 121 689 0 724Z"/>
<path fill="#333a79" d="M54 476L88 498 121 689 78 653Z"/>
<path fill="url(#arch)" d="M280 122Q54 230 54 476L88 498Q88 281 280 168Z"/>
<path fill="#608dcc" d="M102 281Q128 234 170 198L198 229Q157 266 135 309Z"/>
<path fill="#9079ab" d="M54 476Q54 416 67 367L100 386Q88 437 88 498Z"/>
<path fill="#b7dded" stroke-width="5" d="M126 275L134 247 158 236 150 263Z"/>
<path fill="#37397d" d="M280 168Q176 229 130 318L190 286 280 312Z"/>
<path fill="#41448a" d="M130 318Q88 397 88 498L125 452 190 286Z"/>
<path fill="#202458" d="M88 498L125 452 169 564 121 689Z"/>
"""
const WINDOW := """
<svg xmlns="http://www.w3.org/2000/svg" width="560" height="1000" viewBox="0 0 560 1000">
<defs>
 <linearGradient id="arch" x2=".1" y2="1">
  <stop stop-color="#7669ac"/><stop offset=".3" stop-color="#404c91"/>
  <stop offset=".8" stop-color="#6262a1"/><stop offset="1" stop-color="#363368"/>
 </linearGradient>
 <linearGradient id="night" x2=".1" y2="1">
  <stop stop-color="#101137"/><stop offset=".38" stop-color="#222466"/>
  <stop offset=".75" stop-color="#46499b"/><stop offset="1" stop-color="#886db2"/>
 </linearGradient>
 <linearGradient id="moon" x2=".55" y2="1">
  <stop stop-color="#fffde4"/><stop offset=".5" stop-color="#ffed98"/>
  <stop offset="1" stop-color="#f1ae52"/>
 </linearGradient>
 <linearGradient id="paper" x2=".25" y2="1">
  <stop stop-color="#ffffec"/><stop offset=".55" stop-color="#ffecbd"/>
  <stop offset="1" stop-color="#e8ad70"/>
 </linearGradient>
 <linearGradient id="wax" x2=".4" y2="1">
  <stop stop-color="#ff7450"/><stop offset=".44" stop-color="#d22938"/>
  <stop offset="1" stop-color="#750f37"/>
 </linearGradient>
 <linearGradient id="trail" x2=".1" y2=".85">
  <stop stop-color="#edaf93"/><stop offset=".44" stop-color="#a98aba"/>
  <stop offset="1" stop-color="#69619a"/>
 </linearGradient>
 <linearGradient id="pine" x2=".35" y2="1">
  <stop stop-color="#50849e"/><stop offset=".54" stop-color="#345a80"/>
  <stop offset="1" stop-color="#273761"/>
 </linearGradient>
</defs>
<rect width="560" height="1000" fill="#221e45"/>
<g stroke="#17152d" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">
 <path fill="url(#night)" d="M280 165Q88 281 88 498L90 705H470L472 498Q472 281 280 165Z"/>
 %s<g transform="translate(560 0) scale(-1 1)">%s</g>
 <path fill="#525795" d="M280 95L314 164 280 231 246 164Z"/>
 <path fill="#b7dbed" stroke-width="5" d="M280 133L293 164 280 191 267 164Z"/>
 <path fill="#756ca8" d="M190 286L280 231 370 286 280 312Z"/>
 <path fill="#535691" d="M190 286L280 231V312Z"/>
 <path fill="url(#moon)" d="M246 345C207 344 178 385 199 421
 C219 454 268 449 286 410C245 426 216 379 246 345Z"/>
 <path fill="#fff4bf" stroke-width="4" d="M262 358L268 374 282 379 268 384 262 400
 256 384 242 379 256 374ZM336 370L341 390 357 397 341 402 336 422 330 402 314 397 330 390Z"/>
 <path fill="#bde6ff" stroke-width="4"
 d="M169 404L174 419 187 424 174 429 169 444 165 429 152 424 165 419Z"/>
 <path fill="#524682" d="M50 721Q157 557 339 675L510 735V820H50Z"/>
 <path fill="#745892" d="M135 744Q318 612 414 626L522 725V820H100Z"/>
 <path fill="#403e72" d="M35 718Q247 640 410 729L504 830H40Z"/>
 <path fill="#373462" d="M197 754Q372 650 525 692V834H197Z"/>
 <path fill="#282853" d="M95 763L160 662 189 714 174 711 198 764Z
 M317 765L367 706 355 709 389 659 439 761Z"/>
 <path fill="#232650" d="M0 755L53 651 33 657 76 531 126 647 102 642 152 700
 128 696 181 767 0 843ZM560 736L473 567 416 673 438 667 388 731 408 727 362 788 560 845Z"/>
 <path fill="url(#pine)" d="M76 531L78 629 126 647ZM78 629L67 681 152 700 102 642Z
 M67 681L60 788 181 767 128 696ZM473 567L464 650 416 673Z
 M438 667L464 650 469 710 388 731ZM408 727L469 710 489 823 362 788Z"/>
 <path fill="#29456e" d="M0 754Q128 706 302 795L560 875V1000H0Z"/>
 <path fill="#465581" d="M560 766Q412 700 252 797L0 900V1000H560Z"/>
 <path fill="#32345f" d="M560 856Q350 768 202 1000H560Z"/>
 <path fill="#302e53" d="M0 850Q141 766 267 817L0 947Z"/>
 <path fill="url(#trail)" d="M250 797Q246 824 299 830Q345 838 266 866Q126 919 115 1000H283
 C207 921 439 862 319 823Q276 811 272 792Z"/>
 <path fill="#edb38f" d="M250 797Q246 824 299 830L319 823Q276 811 272 792Z"/>
 <path fill="#53487c" d="M218 802V753L259 709 300 750V790Z"/>
 <path fill="#302659" d="M300 750L343 746V779L300 790Z"/>
 <path fill="#782d4e" d="M209 756L258 698 307 748 299 757 259 720 217 761Z"/>
 <path fill="#b65265" d="M258 698L313 703 352 742 307 748Z"/>
 <path fill="#ffc76e" stroke-width="6" d="M249 797V766Q260 746 273 766V794Z"/>
 <path fill="#ffe79d" stroke-width="5" d="M314 757L330 754V770L314 775Z"/>
 <g transform="translate(-4 -2) rotate(-14 273 535)" stroke="#281c2b" stroke-width="10">
  <path fill="#d9945f" d="M138 462L145 456H401L408 462V608L402 614H144L138 608Z"/>
  <path fill="#f5cf96" stroke-width="6" d="M143 468L274 548 143 605Z"/>
  <path fill="#e5ab70" stroke-width="6" d="M403 467L271 548 403 605Z"/>
  <path fill="url(#paper)" d="M141 608L258 521H288L405 608 401 614H145Z"/>
  <path fill="#f3bc73" stroke="none" d="M154 609L231 555 187 601 391 609Z"/>
  <path fill="url(#paper)" d="M139 462L145 456H401L407 462 293 555Q273 568 253 555Z"/>
  <path fill="#ffffeb" stroke="none" d="M153 462H386L338 471 200 475 211 503Z"/>
  <path fill="none" stroke="#b67746" stroke-width="4" d="M164 470L258 546M380 470L288 546"/>
  <path fill="url(#wax)" stroke-width="7" d="M267 511Q285 506 296 520Q312 525 310 543
  Q320 560 302 572Q296 590 275 587Q257 594 247 578Q231 573 235 555
  Q227 536 243 527Q245 512 267 511Z"/>
  <circle cx="273" cy="550" r="25" fill="#ae1735" stroke="#6d1630" stroke-width="5"/>
  <path fill="#ffb777" stroke="none" d="M273 551Q261 540 273 530Q285 540 273 551Z
  M271 569V559Q257 559 255 544Q269 544 273 556Q277 544 291 544Q289 559 275 559V569Z"/>
  <path fill="none" stroke="#f97452" stroke-width="4" d="M251 536Q260 521 279 524"/>
 </g>
</g>
</svg>
"""


static func install(content: GameContent, id: StringName) -> void:
	var key := GlassPieces.ROOT + "art/%s.jpg" % ART
	if not GlassPieces._textures.has(key):
		var panel := Image.new()
		if panel.load_svg_from_string(WINDOW % [ARCH, ARCH]) != OK:
			push_error("Could not draw Night Mail.")
			return
		panel.generate_mipmaps()
		GlassPieces._textures[key] = ImageTexture.create_from_image(panel)
	content._art[String(id)] = ART
