class_name CrouchComponent
extends Node
## Lowers the whole body: a shorter capsule and hurtbox, slower steps, lower eyes.

const STAND_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.1

@export var speed_mult: float = 0.55

var crouched := false
var blend := 0.0   # 0 = standing, 1 = fully down; the camera and the animation read this
var _shapes: Array[CollisionShape3D] = []

@onready var body := get_parent() as Combatant

## Takes our own copies of the two capsules, so crouching doesn't shrink every knight.
func _ready() -> void:
	for path: NodePath in [^"CollisionShape3D", ^"Hurtbox/CollisionShape3D"]:
		var node := body.get_node(path) as CollisionShape3D
		node.shape = node.shape.duplicate()
		_shapes.append(node)

## Lets the keys decide, then moves smoothly between the two heights.
func _physics_process(delta: float) -> void:
	if not body.state_machine.current.locks_crouch:
		_read_keys(body.intent)
	blend = move_toward(blend, 1.0 if crouched else 0.0, delta * 6.0)
	body.animation.crouch = blend

## Crouches or stands. Standing up needs room above the head.
func set_crouched(on: bool) -> void:
	if on == crouched or (not on and not has_headroom()):
		return
	crouched = on
	var height := CROUCH_HEIGHT if on else STAND_HEIGHT
	for node in _shapes:
		(node.shape as CapsuleShape3D).height = height
		node.position.y = height * 0.5   # keep the bottom at the feet
	body.movement.set_speed_mult(&"crouch", speed_mult if on else 1.0)

## Would the body still fit if it stood up now?
func has_headroom() -> bool:
	return not body.test_move(body.global_transform, Vector3.UP * (STAND_HEIGHT - CROUCH_HEIGHT))

## Jumping and sprinting stand us up; the crouch key toggles.
func _read_keys(intent: CombatIntent) -> void:
	if intent.jump or (intent.sprint and intent.move_dir != Vector3.ZERO and body.is_on_floor()):
		set_crouched(false)
	elif intent.crouch_pressed and body.is_on_floor():
		set_crouched(not crouched)
