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

@onready var arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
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
func _process(delta: float) -> void:
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	rotation.y -= look.x * stick_sensitivity * delta
	_add_pitch(-look.y * stick_sensitivity * delta)
