class_name PlayerController
extends Controller

const CAMERA_RIG := preload("res://controllers/camera_rig.tscn")

var camera_pivot: Node3D
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	super() # runs Controller._ready, which sets combatant
	camera_pivot = CAMERA_RIG.instantiate()
	camera_pivot.position = Vector3(0.0, 1.6, 0.0)
	# The parent is still setting up, so add the child at the end of the frame.
	combatant.add_child.call_deferred(camera_pivot)


func update_intent(_intent: CombatIntent, _delta: float) -> void:
	if not camera_pivot.is_inside_tree():
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := camera_pivot.global_basis * Vector3(input.x, 0.0, input.y)
	direction.y = 0.0
	_intent.move_dir = direction.normalized()
	_intent.sprint = Input.is_action_pressed("sprint")
	_intent.attack_light = Input.is_action_just_pressed("attack_light")
	_intent.attack_heavy = Input.is_action_just_pressed("attack_heavy")
	_intent.block = Input.is_action_pressed("block")
	_intent.dodge = Input.is_action_just_pressed("dodge")

	# First person: face where the camera looks.
	_intent.use_face_yaw = camera_pivot.get("first_person") == true
	if _intent.use_face_yaw:
		# The pivot looks along -Z and the model faces +Z: add half a turn.
		_intent.face_yaw = camera_pivot.global_rotation.y + PI