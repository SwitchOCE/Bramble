extends RefCounted
## Three seedlings take root in a fallen trunk. The tall window follows
## the rain from the canopy into the white threads under the bark.

const ART := "trial-nurse-log-glass"
const WINDOW := """
<svg xmlns="http://www.w3.org/2000/svg" width="560" height="1000" viewBox="0 0 560 1000">
<defs>
 <linearGradient id="rain" x2=".12" y2="1">
  <stop stop-color="#282345"/><stop offset=".45" stop-color="#5c4c96"/>
  <stop offset="1" stop-color="#9182b5"/>
 </linearGradient>
 <linearGradient id="leaf" x2=".2" y2=".95">
  <stop stop-color="#ffffaa"/><stop offset=".47" stop-color="#c2f74b"/>
  <stop offset="1" stop-color="#47b84d"/>
 </linearGradient>
 <linearGradient id="bark" x2=".2" y2="1">
  <stop stop-color="#e58745"/><stop offset=".5" stop-color="#a54930"/>
  <stop offset="1" stop-color="#54232f"/>
 </linearGradient>
 <linearGradient id="wood" x2=".45" y2=".9">
  <stop stop-color="#ffe498"/><stop offset="1" stop-color="#dd6c35"/>
 </linearGradient>
</defs>
<rect width="560" height="1000" fill="#172436"/>
<g stroke="#19182b" stroke-width="8" stroke-linejoin="round" stroke-linecap="round">
 <path fill="url(#rain)" d="M0 0H560V724H0Z"/>
 <path fill="#464475" d="M0 136L162 208 105 418 0 539ZM560 110L425 177 383 358 560 426Z"/>
 <path fill="#34325d" d="M162 208L313 88 258 316 105 418ZM425 177L560 0H313Z"/>
 <path fill="#7263a1" d="M313 88L425 177 383 358 258 316Z"/>
 <path fill="#51447d" d="M0 539L105 418 258 316 192 568 0 681ZM560 426L383 358 490 557Z"/>
 <path fill="#393459" d="M0 0H313L255 143 162 208 0 136ZM560 110L425 177 560 0Z"/>
 <path fill="#244660" d="M0 64Q140 65 261 288L170 257 197 299 82 236 95 275 0 233Z"/>
 <path fill="#337579" d="M0 64Q140 65 261 288L142 197 93 148Z"/>
 <path fill="#244a62" d="M560 84Q448 93 346 264L396 249 374 286 475 216 465 249 560 190Z"/>
 <path fill="#448587" d="M560 84Q448 93 346 264L458 164Z"/>
 <g stroke-width="6">
  <path fill="#b9edf2" d="M315 168Q315 233 312 244C297 275 255 253 273 224Z
  M151 311L148 363C138 389 106 372 120 350ZM439 263L438 327C430 356 392 343 405 316Z"/>
  <path fill="#73b4e2" d="M315 168L288 242 312 244ZM439 263L419 329 438 327Z"/>
  <path fill="none" stroke="#aca3cd" d="M210 289L192 362M363 247L348 308M502 274L468 407"/>
 </g>
 <path fill="#275463" d="M0 518Q109 488 216 589L308 722H0Z"/>
 <path fill="#346570" d="M560 457Q468 465 369 604L265 715H560Z"/>
 <path fill="#1d3d4e" d="M0 582L107 607 277 663 468 544 560 595V865H0Z"/>
 <path fill="#29575b" d="M0 617L162 704 70 757 0 727ZM560 614L380 651 480 729 560 698Z"/>
 <path fill="#423047" d="M0 787L164 703 257 732 411 641 560 741V1000H0Z"/>
 <path fill="#55364c" d="M0 787L164 703 257 732 138 855 0 887ZM560 741L411 641 319 793 466 854Z"/>
 <path fill="#34253d" d="M0 887L138 855 319 793 466 854 560 814V1000H0Z"/>
 <path fill="#50324a" d="M0 1000L138 855 284 916 466 854 560 1000Z"/>
 <g fill="#eed49b" stroke-width="6">
  <path d="M184 623Q199 697 295 750L340 807 419 782 351 826 412 920 330 841
  315 870 307 817 255 763 183 776 230 746Q141 683 147 636Z"/>
  <path d="M360 588Q302 651 338 703L429 711 354 725 385 771 312 719 275 768
  250 837 276 905 235 868 188 934 213 859 201 807 233 824 264 745 299 690
  Q291 617 319 589Z"/>
 </g>
 <path fill="#23594b" d="M0 772L29 666 49 706 65 600 105 675 150 654 178 727 89 739Z
 M560 747L512 679 463 697 443 636 392 656 427 595 560 574Z"/>
 <path fill="#579945" d="M0 772L65 600 105 675ZM560 574L463 697 443 636Z"/>
 <g stroke-width="10">
  <path fill="url(#bark)" d="M139 530L394 468 429 492 453 545 434 590
  369 613 334 599 307 629 188 667Z"/>
  <path fill="#733337" d="M181 635L284 597 319 603 353 573 453 545 434 590
  369 613 334 599 307 629 188 667Z"/>
  <path fill="#e68e44" stroke-width="6" d="M215 570L343 527 407 527 359 544 333 541
  285 568 243 587Z"/>
  <path fill="#3c2030" stroke-width="5" d="M408 567L433 552 421 580 363 590Z
  M255 622L295 610 276 626 237 638Z"/>
  <path fill="url(#wood)" d="M128 538Q165 510 202 544L238 584 234 632
  Q221 676 171 663Q117 647 108 590Z"/>
  <path fill="#c35a35" stroke-width="7" d="M148 560Q178 545 205 581Q235 631 194 640
  Q150 642 136 592Z"/>
  <path fill="#ffbb62" stroke-width="6" d="M159 579Q184 560 200 605Q194 637 165 612Z"/>
  <path fill="#592437" stroke-width="5" d="M108 590L173 602 148 609 143 634Z"/>
 </g>
 <g stroke="#142b2b" stroke-width="9">
  <path fill="#428442" d="M99 562Q82 529 118 515Q122 489 160 503L229 477 286 489
  350 458Q379 429 398 453Q456 429 460 492L435 513Q417 478 394 510L354 502
  Q333 509 324 552Q307 574 288 541L281 519 244 532Q247 592 215 559L190 536
  Q148 520 99 562Z"/>
  <path fill="#8ec73e" stroke-width="6" d="M99 562Q82 529 118 515Q122 489 160 503
  L229 477 286 489 350 458Q379 429 398 453Q456 429 460 492L409 471 382 487
  349 480 298 504 247 502 206 520 153 515Z"/>
  <path fill="#98dd49" d="M172 519L150 457 171 458 193 515ZM265 503L269 401 292 397
  287 500ZM354 483L378 418 397 420 375 486Z"/>
  <path fill="url(#leaf)" d="M166 478Q106 477 120 416Q161 413 166 478Z
  M166 478Q162 423 220 411Q231 466 166 478Z"/>
  <path fill="url(#leaf)" d="M280 418Q204 420 207 360Q274 351 280 418Z
  M280 418Q268 347 340 344Q348 402 280 418Z"/>
  <path fill="url(#leaf)" d="M384 447Q325 456 334 404Q383 390 384 447Z
  M384 447Q397 381 428 404Q436 454 384 447Z"/>
  <path fill="#55b342" stroke-width="5" d="M166 478Q106 477 120 416ZM166 478L220 411
  Q231 466 166 478ZM280 418Q204 420 207 360ZM280 418L340 344Q348 402 280 418Z
  M384 447Q325 456 334 404ZM384 447L428 404Q436 454 384 447Z"/>
 </g>
</g>
</svg>
"""


static func install(content: GameContent, id: StringName) -> void:
	var key := GlassPieces.ROOT + "art/%s.jpg" % ART
	if not GlassPieces._textures.has(key):
		var panel := Image.new()
		if panel.load_svg_from_string(WINDOW) != OK:
			push_error("Could not draw Nurse Log.")
			return
		panel.generate_mipmaps()
		GlassPieces._textures[key] = ImageTexture.create_from_image(panel)
	content._art[String(id)] = ART
