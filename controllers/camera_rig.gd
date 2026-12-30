class_name CameraRig
extends Node3D


# Measured in the knight's own space: +Y is up, +Z is the way he faces.
const EYE_FROM_HEAD := Vector3(0.0, 0.08, 0.10)   # from the Head bone to the eyes
const EYE_REST := Vector3(0.0, 1.65, 0.12)
const EYE_MIN := Vector3(-0.12, 1.30, 0.0)        # limits, so a dodge roll
const EYE_MAX := Vector3(0.12, 1.80, 0.50)        # doesn't roll the camera


@export var crosshair_size: float = 5.0   # pixels
@export var crosshair_color: Color = Color(1.0, 1.0, 1.0, 0.7)

var _crosshair: CanvasLayer

@export var eye_follow_speed: float = 6.0         # lower = steadier, higher = tighter

var _knight: Combatant
var _skeleton: Skeleton3D
var _head_bone := -1
var _body_view: FirstPersonBody
var _aim: ViewAim
var _eye := EYE_REST
var _lift := 0.0
var aim_offset := 0.0   # radians, extra pitch for the arms; the slide uses it
var _view_tween: Tween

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

@onready var _stance: ViewStance = $Stance
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group(&"camera_rig")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_make_crosshair()
	set_first_person.call_deferred(true)
	# Don't let the arm collide with our own knight's capsule.
	var body := get_parent() as CollisionObject3D
	arm.add_excluded_object(body.get_rid())
	#for model in body.get_node("Model").find_children("*", "MeshInstance3D", true, false):
	#	(model as MeshInstance3D).layers = 1 << (BODY_LAYER - 1) # layer 2 only
	_knight = get_parent() as Combatant
	_skeleton = get_parent().find_child("GeneralSkeleton", true, false) as Skeleton3D
	if _skeleton:
		_head_bone = _skeleton.find_bone("Head")
		_body_view = FirstPersonBody.new()
		add_child(_body_view)
		_body_view.setup(_skeleton)
		_aim = ViewAim.new()
		_aim.view = self
		_aim.arm_bones = FirstPersonBody.upper_arms(_skeleton)
		_aim.active = false
		_skeleton.add_child(_aim)
		# First in line, so the second hand's IK works from the turned arms.
		_skeleton.move_child(_aim,0)
	


 # toggles a smooth animation between first-person and third-person views
func toggle_view() -> void:
	set_first_person(not first_person)
	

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
	_update_first_person(delta)
	_stance.apply(delta)
	_update_shake(delta)
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if look != Vector2.ZERO:
		rotation.y -= look.x * stick_sensitivity * delta
		_add_pitch(-look.y * stick_sensitivity * delta)
		_look_idle = 0.0
	_follow_lock(delta)
	_update_crosshair()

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


## Goes to first person (true) or third person (false), with a short glide.
func set_first_person(on: bool) -> void:
	first_person = on
	if _view_tween:
		_view_tween.kill()
	_view_tween = create_tween().set_parallel()
	_view_tween.tween_property(arm, "spring_length", 0.0 if on else third_person_length, 0.25)
	_view_tween.tween_property(arm, "position:x", 0.0 if on else third_person_offset, 0.25)
	if on:
		# Glide to the eyes from wherever the rig is now.
		_eye = Basis(Vector3.UP, rotation.y + PI).inverse() * position
		# Hide the head just before the camera reaches it.
		_view_tween.tween_callback(set_head_hidden.bind(true)).set_delay(0.2)
	else:
		_view_tween.tween_property(self, "position", Vector3(0.0, 1.6, 0.0), 0.25)
		set_head_hidden(false)
	_add_pitch(0.0)   

## Hides or shows our own head. Day 19's spectator camera calls this too.
func set_head_hidden(on: bool) -> void:
	if _body_view:
		_body_view.set_active(on)
	if _aim:
		_aim.active = on


## Every frame in first person: keeps the camera at the eyes, on the ground or a wall.
func _update_first_person(delta: float) -> void:
	if not first_person:
		return
	var state: State = _knight.state_machine.current
	var on_wall: bool = state != null and state.hands_free
	var ahead: Vector3 = _knight.model.basis.z
	var body_yaw: float = atan2(ahead.x, ahead.z)

	if on_wall:
		# Look around, but not through your own back.
		var middle: float = body_yaw + PI
		rotation.y = middle + clampf(wrapf(rotation.y - middle, -PI, PI), -1.75, 1.75)

	# Where are the eyes? Measured from the feet, along the way the body faces.
	var target: Vector3 = EYE_REST
	if _head_bone != -1:
		var head: Vector3 = _knight.to_local(
				_skeleton.global_transform * _skeleton.get_bone_global_pose(_head_bone).origin)
		target = Basis(Vector3.UP, body_yaw).inverse() * head
		if on_wall:
			target += Vector3(0.0, EYE_FROM_HEAD.y, 0.0)   # not forward, into the rock
		else:
			target = (target + EYE_FROM_HEAD).clamp(EYE_MIN, EYE_MAX)
	_eye = _eye.lerp(target, 1.0 - exp(-eye_follow_speed * delta))
	# On a wall the eyes stay with the body; otherwise they turn with the view.
	var eye_yaw: float = body_yaw if on_wall else rotation.y + PI
	position = Basis(Vector3.UP, eye_yaw) * _eye

	if _aim == null:
		return
	if on_wall:
		_aim.pitch = 0.0
		_lift = 0.0
		return
	var lift_deg := 15.0
	if _knight.weapon and _knight.weapon.stance:
		lift_deg = _knight.weapon.stance.fp_arm_lift_deg
	var calm: bool = state != null and (state.name == &"Idle" or state.name == &"Move")
	_lift = move_toward(_lift, deg_to_rad(lift_deg) if calm else 0.0, deg_to_rad(120.0) * delta)
	var look: float = arm.rotation.x
	if look < 0.0:
		look *= 0.5
	_aim.pitch = look + _lift + aim_offset


## Makes a small dot in the middle of the screen, hidden until first person needs it.
func _make_crosshair() -> void:
	_crosshair = CanvasLayer.new()
	_crosshair.visible = false
	add_child(_crosshair)
	var dot := ColorRect.new()
	dot.color = crosshair_color
	dot.custom_minimum_size = Vector2(crosshair_size, crosshair_size)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE   # don't swallow mouse movement
	_crosshair.add_child(dot)
	dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

## Shows the dot in first person only, and hides it while locked on or spectating.
func _update_crosshair() -> void:
	_crosshair.visible = first_person and lock_target == null and camera.is_current()
