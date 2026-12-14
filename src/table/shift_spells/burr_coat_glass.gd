extends RefCounted
## An open chestnut husk wraps around the nut in two layers of spiny armour.
## The shop crop keeps the glossy kernel and the pale thorn tips together.

const ART := "trial-burr-coat-glass"
const WINDOW := """
<svg xmlns="http://www.w3.org/2000/svg" width="560" height="1000" viewBox="0 0 560 1000">
<defs>
 <radialGradient id="wood">
  <stop stop-color="#486f68"/><stop offset=".6" stop-color="#224947"/>
  <stop offset="1" stop-color="#142936"/>
 </radialGradient>
 <linearGradient id="husk" x2=".15" y2="1">
  <stop stop-color="#ffde78"/><stop offset=".54" stop-color="#b2b53e"/>
  <stop offset="1" stop-color="#507126"/>
 </linearGradient>
 <linearGradient id="chestnut" x2=".62" y2="1">
  <stop stop-color="#ffb04b"/><stop offset=".33" stop-color="#ce5322"/>
  <stop offset=".68" stop-color="#952720"/><stop offset="1" stop-color="#521722"/>
 </linearGradient>
 <linearGradient id="copper" x2=".15" y2=".95">
  <stop stop-color="#ce6734"/><stop offset="1" stop-color="#802f2d"/>
 </linearGradient>
</defs>
<rect width="560" height="1000" fill="url(#wood)"/>
<g stroke="#1d1c20" stroke-width="8" stroke-linecap="round" stroke-linejoin="round">
 <path fill="#1d3e43" d="M0 0H560L425 183 257 214 96 312 0 450Z"/>
 <path fill="#355354" d="M0 62L259 126 378 202 239 274 46 244Z"/>
 <path fill="#2f615c" d="M0 450L96 312 239 274 163 428 0 606Z"/>
 <path fill="#265357" d="M560 81L425 183 357 321 560 487Z"/>
 <path fill="#1b373c" d="M560 487L478 380 438 492 479 643 560 704Z"/>
 <path fill="#1d3d41" d="M0 606L133 513 243 717 0 934ZM560 642L362 560 302 739 560 889Z"/>
 <path fill="#572c2a" d="M0 754Q91 634 61 362L101 300Q189 194 391 168L560 82V158L401 210
 Q213 232 137 312Q104 395 129 501Q183 719 0 886Z"/>
 <path fill="#925037" d="M61 362L101 300Q189 194 391 168L560 82V105L393 190
 Q158 214 95 361L88 484Z"/>
 <path fill="#923f2d" d="M370 187Q313 257 296 401L268 413Q269 222 330 193Z"/>
 <path fill="url(#copper)" d="M305 222Q253 134 202 129L209 146 145 136 158 159
 45 190 124 222 109 235 181 237 171 254Q213 266 305 222Z"/>
 <path fill="#e29a49" d="M305 222L202 129 209 146 145 136 158 159 45 190 172 184Z"/>
 <path fill="none" stroke-width="6" d="M172 184L209 146M203 193L171 254"/>
 <path fill="#997838" d="M347 209Q408 206 461 241L443 248 494 282 481 290
 514 380 433 337 441 355Q339 299 347 209Z"/>
 <path fill="#65452b" d="M347 209L411 272 514 380 433 337 441 355Q339 299 347 209Z"/>
 <path fill="#5d7334" d="M65 854L101 757 125 771 190 701 178 729 209 719 245 821Z"/>
 <path fill="#354e3a" d="M65 854L190 701 178 729 209 719 245 821Z"/>
 <path fill="#284944" d="M0 939Q185 817 256 787Q357 772 560 603V1000H0Z"/>
 <path fill="#7d4931" d="M0 828Q208 790 383 677L560 564V628L414 709
 Q259 767 165 873L0 922Z"/>
 <path fill="#b76a39" d="M0 828Q208 790 383 677L560 564V587L395 698Q219 777 0 870Z"/>
 <path fill="#913f2d" d="M252 771L287 692 333 681 375 664 364 704 321 735Z"/>
 <path fill="url(#copper)" d="M254 763Q390 696 437 739L415 748 486 769
 461 781 558 853 424 832 438 851 353 830 361 850Q292 837 254 763Z"/>
 <path fill="#c67737" d="M254 763Q371 724 437 739L415 748 486 769 461 781 558 853 399 785Z"/>
 <path fill="none" d="M296 821L354 779 415 748M438 851L436 800"/>
 <path fill="#996235" d="M254 763Q176 776 164 844L183 832Q179 886 227 957
 L242 891 257 907 271 844 287 857Q296 792 254 763Z"/>
 <path fill="#d09043" d="M254 763L227 957 242 891 257 907 271 844 287 857Q296 792 254 763Z"/>
 <g stroke-width="10">
  <path fill="#889434" d="M168 539L111 482 167 479 137 415 204 439 196 365
  253 415 309 418 367 359 356 435 418 402 400 471 452 469 407 541Z"/>
  <path fill="#e7d560" d="M164 469L137 415 204 439 196 365 248 449Z
  M324 457L367 359 356 435 418 402 400 471Z"/>
  <path fill="url(#chestnut)" d="M286 365Q290 389 326 400Q390 430 382 506
  Q365 588 282 588Q190 588 178 507Q165 437 237 405Q267 392 286 365Z"/>
  <path fill="#772025" stroke="none" d="M285 383Q410 473 345 531L309 526Q373 455 285 383Z"/>
  <path fill="#ffcf8c" stroke="none" d="M205 468Q219 425 273 411L255 428 229 456Z"/>
  <path fill="#ffebae" stroke="none" d="M200 491L204 475 221 467 213 485Z"/>
  <path fill="#edb476" stroke-width="7" d="M198 515Q267 470 367 512L340 570 232 578Z"/>
  <path fill="#ffdf9a" stroke="none" d="M215 515Q258 487 325 504L262 511 232 531Z"/>
  <path fill="url(#husk)" d="M133 520L204 558 160 473 255 567 277 533 300 568
  400 469 354 558 431 518 398 566 426 572 353 606 350 642 277 665
  206 642 202 607 125 580 169 573Z"/>
  <path fill="#758e32" stroke-width="7" d="M133 520L244 591 277 665 206 642 202 607
  125 580 169 573ZM431 518L316 595 277 665 350 642 353 606 426 572 398 566Z"/>
  <path fill="#efc64f" stroke-width="7" d="M160 473L255 567 277 620 204 558Z
  M400 469L354 558 280 620 300 568Z"/>
  <path fill="#ffe987" stroke-width="7" d="M277 533L318 595 277 665 244 591Z"/>
  <path fill="#9eac35" stroke-width="5" d="M277 533V665L318 595Z"/>
 </g>
</g>
</svg>
"""


static func install(content: GameContent, id: StringName) -> void:
	var key := GlassPieces.ROOT + "art/%s.jpg" % ART
	if not GlassPieces._textures.has(key):
		var panel := Image.new()
		if panel.load_svg_from_string(WINDOW) != OK:
			push_error("Could not draw Burr Coat.")
			return
		panel.generate_mipmaps()
		GlassPieces._textures[key] = ImageTexture.create_from_image(panel)
	content._art[String(id)] = ART
