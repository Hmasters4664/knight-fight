class_name MovementComponent
extends Node

@export var walk_speed: float = 3.5
@export var run_speed: float = 6.5
@export var turn_speed: float = 10.0

var _speed_mults := {}   # reason -> multiplier, for example &"crouch" -> 0.55

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
@onready var body := get_parent() as Combatant


func move(intent: CombatIntent, delta: float, speed_mult: float = 1.0) -> void:
	if not body.is_on_floor():
		body.velocity.y -= gravity * delta
	var speed := (run_speed if intent.sprint else walk_speed) * speed_mult * total_speed_mult()
	body.velocity.x = intent.move_dir.x * speed
	body.velocity.z = intent.move_dir.z * speed
	if intent.lock_target:
		face_towards(intent.lock_target.global_position, delta)
	elif intent.use_face_yaw:
		body.model.rotation.y = intent.face_yaw # first person: snap to the view
	elif intent.move_dir != Vector3.ZERO:
		face_direction(intent.move_dir, delta)
	body.move_and_slide()


func face_direction(direction: Vector3, delta: float) -> void:
	var yaw := atan2(direction.x, direction.z)
	body.model.rotation.y = lerp_angle(body.model.rotation.y, yaw, turn_speed * delta)


func face_towards(target: Vector3, delta: float) -> void:
	var direction: Vector3 = target - body.global_position
	direction.y = 0.0
	if direction.length_squared() > 0.01:
		face_direction(direction.normalized(), delta)


func move_forward(speed: float, delta: float) -> void:
	move_direction(body.model.global_basis.z.normalized(), speed, delta)
	



func move_direction(dir: Vector3, speed: float, delta: float) -> void:
	if not body.is_on_floor():
		body.velocity.y -= gravity * delta
	body.velocity.x = dir.x * speed
	body.velocity.z = dir.z * speed

	body.move_and_slide()

## Slows us down (or speeds us up) for a named reason. 1.0 removes the reason.
func set_speed_mult(reason: StringName, mult: float) -> void:
	if is_equal_approx(mult,1.0):
		_speed_mults.erase(reason)
	else:
		_speed_mults[reason] = mult


## All the reasons multiplied together.
func total_speed_mult() -> float:
	var total := 1.0
	for mult: float in _speed_mults.values():
		total *= mult
	return total