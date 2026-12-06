extends CharacterBody3D


@export var walk_speed: float = 3.5
@export var run_speed: float = 6.5
@export var turn_speed: float = 10

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var model: Node3D = $Model

@onready var camera_pivot: Node3D = $CameraPivot

@onready var animation_player: AnimationPlayer = $AnimationPlayer


func _update_animation() -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	var animation: StringName = &"UAL1_Standard/Idle"
	if speed > 5.0:
		animation = &"UAL1_Standard/Jog_Fwd"
	elif speed > 0.1:
		animation = &"UAL1_Standard/Walk"
	
	if animation_player.current_animation != animation:
		animation_player.play(animation, 0.2)

func _physics_process(delta: float) -> void:
	var rig := camera_pivot as Node3D
	# Add the gravity.
	if not is_on_floor():
		velocity.y -= gravity * delta

	# 2. Read input as a 2D vector: x = left/right, y = forward/back.
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := camera_pivot.global_basis * Vector3(input_dir.x, 0.0, input_dir.y)
	dir.y = 0.0
	dir = dir.normalized()
	# Determine speed and set the speed velocity
	var speed := run_speed if Input.is_action_pressed("sprint") else walk_speed
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed

	if rig.get("first_person"):
	# The pivot looks along -Z and the model faces +Z, so add half a turn (PI).
		model.rotation.y = rig.rotation.y + PI

	#turn the model towards the movement direction
	elif dir != Vector3.ZERO:
		var target_yaw := atan2(dir.x, dir.z)
		model.rotation.y = lerp_angle(model.rotation.y, target_yaw, turn_speed * delta)


	move_and_slide()
	_update_animation()
