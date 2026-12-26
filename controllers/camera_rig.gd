class_name CameraRig
extends Node3D

@export var mouse_sensitivity: float = 0.003
@export var stick_sensitivity: float = 3.0
@export var min_pitch_deg: float = -60.0 # minimum pitch angle in degrees (How far I look up or down)
@export var max_pitch_deg: float = 30.0 # maximum pitch angle in degrees (How far I look up or down)
@export var first_person_min_pitch_deg: float = -45.0 # minimum pitch angle in degrees (How far I look up or down)
@export var first_person_max_pitch_deg: float = 70.0 # maximum pitch angle in degrees (How far I look up or down)
@export var third_person_length: float = 3.5
@export var third_person_offset: float = 0.6
const BODY_LAYER := 2
var _head_hider: HeadHider

var first_person: bool = false

@export var max_shake_offset: float = 0.25   # metres
@export var max_shake_roll_deg: float = 2.0
var trauma := 0.0

@onready var arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D

signal flicked(direction: int ) # -1 = left, +1 = right


const FLICK_PIXELS := 150.0

@export var lock_free_time: float = 1.2      # seconds without looking around before the view swings back
@export var lock_follow_speed: float = 4.0   # how fast it swings back; 0 = never
var _look_idle := 0.0   # seconds since you last moved the camera
var lock_target : Node3D = null:
	set(value):
		lock_target = value
		_look_idle = INF


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group(&"camera_rig")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Don't let the arm collide with our own knight's capsule.
	var body := get_parent() as CollisionObject3D
	arm.add_excluded_object(body.get_rid())
	#for model in body.get_node("Model").find_children("*", "MeshInstance3D", true, false):
	#	(model as MeshInstance3D).layers = 1 << (BODY_LAYER - 1) # layer 2 only
	var skeleton := get_parent().find_child("GeneralSkeleton", true, false) as Skeleton3D
	if skeleton:
		_head_hider = HeadHider.new()
		skeleton.add_child(_head_hider)


 # toggles a smooth animation between first-person and third-person views
func toggle_view() -> void:
	first_person = not first_person
	# Animate all three changes together over a quarter of a second.
	var camera_tween := create_tween().set_parallel()
	camera_tween.tween_property(arm, "spring_length", 0.0 if first_person else third_person_length, 0.25)
	camera_tween.tween_property(arm, "position:x", 0.0 if first_person else third_person_offset, 0.25)
	camera_tween.tween_property(self, "position:y", 1.65 if first_person else 1.6, 0.25)
	if _head_hider:
		_head_hider.hidden = first_person
	camera_tween.tween_property(camera, "position:z", -0.2 if first_person else 0.0, 0.25)
	_add_pitch(0.0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= event.relative.x * mouse_sensitivity
		_add_pitch(-event.relative.y * mouse_sensitivity)
		_look_idle = 0.0

	elif event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	elif event.is_action_pressed("toggle_view"):
		toggle_view()


func _add_pitch(amount: float) -> void:
	var low := first_person_min_pitch_deg if first_person else min_pitch_deg
	var high := first_person_max_pitch_deg if first_person else max_pitch_deg
	arm.rotation.x = clampf(arm.rotation.x + amount, deg_to_rad(low), deg_to_rad(high))


# Called every frame. 'delta' is the elapsed time since the previous frame.
## Turns the camera with the gamepad stick, then lets the lock steer it.
func _process(delta: float) -> void:
	_update_shake(delta)
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if look != Vector2.ZERO:
		rotation.y -= look.x * stick_sensitivity * delta
		_add_pitch(-look.y * stick_sensitivity * delta)
		_look_idle = 0.0
	_follow_lock(delta)

## Swings the view back to the locked enemy once you've stopped looking around.
func _follow_lock(delta: float) -> void:
	_look_idle += delta
	if lock_target == null or  _look_idle < lock_free_time:
		return
	var to_target: Vector3 = lock_target.global_position - global_position
	# The pivot looks along -Z, so the yaw that points it at `to` is atan2(-x, -z)
	var yaw := atan2(-to_target.x, -to_target.z)
	rotation.y = lerp_angle(rotation.y, yaw, lock_follow_speed * delta)
	if first_person:
		# Also tilt to look at his chest, not over his head. _add_pitch keeps the limits.
		var flat_distance : float = Vector2(to_target.x,to_target.z).length()
		var pitch := atan2(to_target.y + 1.3, flat_distance)
		_add_pitch(lerp_angle(arm.rotation.x, pitch, lock_follow_speed * delta) - arm.rotation.x)



## Adds camera shake. 1.0 is the strongest.
func add_trauma(amount: float) -> void:
	trauma = minf(trauma + amount, 1.0)



## Shakes the camera and lets the shake fade out.
func _update_shake(delta: float) -> void:
	trauma = maxf(trauma - delta * 1.5, 0.0)
	var shake = pow(trauma, 2)
	if first_person:
		shake *= 0.4
	
	camera.h_offset = max_shake_offset * shake * randf_range(-1.0, 1.0)
	camera.v_offset = max_shake_offset * shake * randf_range(-1.0, 1.0)
	camera.rotation.z = deg_to_rad(max_shake_roll_deg) * shake * randf_range(-1.0, 1.0)