extends ParkourState
## A low slide out of a sprint. Ends in a crouch, or in a jump.

@export var start_speed: float = 8.5
@export var friction: float = 6.0    # m/s lost per second
@export var end_speed: float = 2.5

var _dir := Vector3.FORWARD
var _speed := 0.0

@onready var _crouch := owner.get_node(^"Crouch") as CrouchComponent

## Drops low and keeps the direction we were running in.
func enter(_msg: Dictionary = {}) -> void:
	locks_crouch = true
	_speed = start_speed
	_dir = Vector3(combatant.velocity.x, 0.0, combatant.velocity.z).normalized()
	_crouch.set_crouched(true)
	combatant.animation.sliding = true

## However the slide ends, the slide pose ends with it.
func exit() -> void:
	combatant.animation.sliding = false

## Loses speed until it's a crouch walk. Jumping out of it keeps the speed.
func physics_update(delta: float) -> void:
	var intent := combatant.intent
	_speed = move_toward(_speed, 0.0, friction * delta)
	combatant.movement.move_direction(_dir, _speed, delta)
	if intent.use_face_yaw:
		combatant.model.rotation.y = intent.face_yaw
	if intent.jump and _crouch.has_headroom():
		_crouch.set_crouched(false)
		machine.transition(&"Air", {"jump": true})
	elif not combatant.is_on_floor():
		machine.transition(&"Air")
	elif _speed <= end_speed or combatant.get_real_velocity().length() < 1.0:
		machine.transition(&"Idle")
