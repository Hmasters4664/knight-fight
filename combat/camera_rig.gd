extends Node3D

@export var mouse_sensitivity: float = 0.003
@export var stick_sensitivity: float = 3.0
@export var min_pitch_deg: float = -60.0
@export var max_pitch_deg: float = 30.0

@onready var arm: SpringArm3D = $SpringArm3D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Don't let the arm collide with our own knight's capsule.
	var body := get_parent() as CollisionObject3D
	arm.add_excluded_object(body.get_rid())

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= event.relative.x * mouse_sensitivity
		_add_pitch(-event.relative.y * mouse_sensitivity)
	elif event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _add_pitch(amount: float) -> void:
	arm.rotation.x = clampf(arm.rotation.x + amount, deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	rotation.y -= look.x * stick_sensitivity * delta
	_add_pitch(-look.y * stick_sensitivity * delta)
