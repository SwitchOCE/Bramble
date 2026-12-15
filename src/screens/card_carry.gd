class_name CardCarry
extends RefCounted
## A card carried by the pointer, after Once Upon a Galaxy (the feel reference's
## baseline-notes.md): picked up, it lifts and grows about a fifth in about five frames, then
## floats; it stays glued to the pointer, hanging from where it was gripped: its top trails the
## hand, leaning back against its sideways travel, more the faster it goes, and it straightens
## within about ten frames when the pointer stops. At speed it also narrows, as Galaxy's card turns
## toward edge-on. The screen calls move() on each pointer motion and step() each frame;
## CardKeeper lands it when it is let go. Carried up or down, it pitches back as it travels
## (foreshortened: drawn shorter), as it leans when carried sideways; both swing past straight a
## little when the hand stops, and settle, for weight.
## Keep the smaller panels readable at speed. The lift starts at the card's actual size so
## catching a card on its way into a hand doesn't snap it down to the hand's scale.

## Scale gained when lifted.
const GROW: float = 0.2
## How far the card rises from where it was grabbed, as a share of its height (31 px on a 220 px
## card).
const RISE: float = 0.14
## The lift's time (6 frames), eased out: quick off the table, slowing as it reaches its height.
const LIFT_TIME: float = 6.0 / 60.0
## Degrees of lean per pixel a second of sideways travel (9 degrees at 1250 px/s), and the most.
const TILT_PER_SPEED: float = 0.0075
const TILT_MAX: float = 12.0
## Per second: how fast the measured speed follows the pointer.
const SPEED_RATE: float = 60.0
## Damped lean and pitch, with a small follow-through when the pointer stops.
const SPRING: float = 34.0
const DAMPING: float = 0.68
## Shorten the card by 6% at 30 px per frame and at most 7%.
const PITCH_PER_SPEED: float = 0.06 / 1800.0
const PITCH_MAX: float = 0.07
## At NARROW_SPEED px/s and over, the card is NARROW of its width narrower.
const NARROW: float = 0.13
const NARROW_SPEED: float = 2500.0

var node: Control
## The pointer's place on the card when it was picked up (before the lift).
var _grab: Vector2
var _start_scale: Vector2
var _pointer: Vector2
var _last: Vector2
var _lift: float = 0.0
var _lift_time: float = 0.0
var _speed: Vector2 = Vector2.ZERO
## The lean in degrees and the pitch (a share of the height), each with its rate of change.
var _tilt: float = 0.0
var _tilt_rate: float = 0.0
var _pitch: float = 0.0
var _pitch_rate: float = 0.0


## Picks up a card under the pointer: it turns and grows about the point gripped from now on, and
## keeps whatever turn it had (a hand card's fan) until its travel or stillness sets one.
func _init(card: Control, pointer: Vector2) -> void:
	node = card
	_start_scale = card.scale
	var turn: Transform2D = Transform2D(card.rotation, card.scale, 0.0, Vector2.ZERO)
	var grip: Vector2 = turn.affine_inverse() * (pointer - card.position - card.pivot_offset)
	grip = (grip + card.pivot_offset).clamp(Vector2.ZERO, card.size)
	CardKeeper.set_pivot(card, grip)
	_grab = pointer - card.position
	_tilt = card.rotation_degrees
	_pointer = pointer
	_last = pointer


## The card's middle as drawn now (lifted, grown and turned), on its parent: where it drops when
## the player has chosen to drop cards by their middle (GameSettings).
func middle() -> Vector2:
	return node.get_transform() * (node.size / 2.0)


func move(pointer: Vector2) -> void:
	_pointer = pointer
	_place()


func step(delta: float) -> void:
	if delta <= 0.0 or not is_instance_valid(node):
		return
	var speed: Vector2 = (_pointer - _last) / delta
	_last = _pointer
	_lift_time += delta
	_lift = 1.0 - pow(1.0 - minf(_lift_time / LIFT_TIME, 1.0), 3.0)
	# Advance the speed filter and spring together. Using the end-of-frame speed for every
	# spring step would make the card react early during a long frame.
	var left: float = delta
	while left > 0.0:
		var dt: float = minf(left, 1.0 / 120.0)
		left -= dt
		_speed = _speed.lerp(speed, 1.0 - exp(-dt * SPEED_RATE))
		var tilt: float = clampf(-_speed.x * TILT_PER_SPEED, -TILT_MAX, TILT_MAX)
		var pitch: float = minf(absf(_speed.y) * PITCH_PER_SPEED, PITCH_MAX)
		_tilt_rate += (SPRING * SPRING * (tilt - _tilt) - 2.0 * DAMPING * SPRING * _tilt_rate) * dt
		_tilt += _tilt_rate * dt
		_pitch_rate += (
			(SPRING * SPRING * (pitch - _pitch) - 2.0 * DAMPING * SPRING * _pitch_rate) * dt
		)
		_pitch += _pitch_rate * dt
	node.rotation_degrees = _tilt
	_place()


func _place() -> void:
	if not is_instance_valid(node):
		return
	var narrow: float = 1.0 - NARROW * minf(absf(_speed.x) / NARROW_SPEED, 1.0)
	var raised: Vector2 = _start_scale.lerp(Vector2.ONE * (1.0 + GROW), _lift)
	node.scale = Vector2(narrow, 1.0 - _pitch) * raised
	node.position = _pointer - _grab - Vector2(0.0, RISE * node.size.y * _lift)
