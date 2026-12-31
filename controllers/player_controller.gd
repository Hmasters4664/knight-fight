class_name PlayerController
extends Controller

const CAMERA_RIG := preload("res://controllers/camera_rig.tscn")

const LOCK_RANGE := 15.0
const LOCK_BREAK_RANGE := 20.0
const LOCK_CONE_DEG := 60.0

var _target: Combatant = null

var camera_pivot: CameraRig
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	super() # runs Controller._ready, which sets combatant
	camera_pivot = CAMERA_RIG.instantiate()
	camera_pivot.position = Vector3(0.0, 1.6, 0.0)
	# The parent is still setting up, so add the child at the end of the frame.
	combatant.add_child.call_deferred(camera_pivot)
	camera_pivot.flicked.connect(func(dir: int) -> void:
		var next := _find_target(dir)
		if next:
			_set_target(next))


func update_intent(intent: CombatIntent, _delta: float) -> void:
	if not camera_pivot.is_inside_tree():
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := camera_pivot.global_basis * Vector3(input.x, 0.0, input.y)
	direction.y = 0.0
	intent.move_dir = direction.normalized()
	intent.sprint = Input.is_action_pressed("sprint")
	intent.attack_light = Input.is_action_just_pressed("attack_light")
	intent.attack_heavy = Input.is_action_just_pressed("attack_heavy")
	intent.block = Input.is_action_pressed("block")
	intent.dodge = Input.is_action_just_pressed("dodge")
	intent.move_input = Vector2(input.x, -input.y)
	intent.jump = Input.is_action_just_pressed("parkour")
	intent.jump_held = Input.is_action_pressed("parkour")
	intent.crouch_pressed = Input.is_action_just_pressed("crouch")
	intent.interact = Input.is_action_pressed("interact")
	intent.interact_pressed = Input.is_action_just_pressed("interact")
	intent.aim_from = camera_pivot.camera.global_position
	intent.aim_dir = -camera_pivot.camera.global_basis.z
	intent.lean = Input.get_axis("lean_left", "lean_right")	
	intent.quick_slot = -1
	for slot in Inventory.QUICK_SLOTS:
		if Input.is_action_just_pressed("quick_%d" % (slot + 1)):
			intent.quick_slot = slot
	intent.aim_from = camera_pivot.camera.global_position


	# First person: face where the camera looks.
	intent.use_face_yaw = camera_pivot.get("first_person") == true
	if intent.use_face_yaw:
		# The pivot looks along -Z and the model faces +Z: add half a turn.
		intent.face_yaw = camera_pivot.global_rotation.y + PI

	if Input.is_action_just_pressed("lock_on"):
		_set_target(null if _target else _find_target())
	elif _target and Input.is_action_just_pressed("next_lock"):	
		_set_target(_next_target())
	if _target and (not _target.is_alive() or _target.global_position.distance_to(combatant.global_position) > LOCK_BREAK_RANGE):
		_set_target(null)
	intent.lock_target = _target


## Picks the best enemy to lock on to: close, and near the middle of the view.
## side: 1 = only to the right, -1 = only to the left, 0 = anywhere in front.
func _find_target(side: int = 0) -> Combatant:
	var camera_forward := -camera_pivot.global_basis.z
	camera_forward.y = 0.0
	var best : Combatant = null
	var best_score := INF
	for node in get_tree().get_nodes_in_group(&"combatants"):
		var _combatant := node as Combatant
		if _combatant == combatant or _combatant == _target or not _combatant.is_alive() or _combatant.team_id == combatant.team_id:
			continue
		var to := _combatant.global_position - combatant.global_position
		to.y = 0.0
		var distance := to.length()
		if distance > LOCK_RANGE:
			continue
		var angle := rad_to_deg(camera_forward.angle_to(to))
		if side == 0 and angle > LOCK_CONE_DEG:
			continue
		# The cross product's y tells left from right: negative means right.
		var is_right := camera_forward.cross(to).y < 0.0
		if side == 1 and not is_right or side == -1 and is_right:
			continue

		var score := distance + angle * 0.1 # prefer close and central
		if score < best_score:
			best_score = score
			best = _combatant
	return best

## Changes the lock-on target, for us and the camera. null = no target.
func _set_target(t: Combatant) -> void:
	_target = t
	camera_pivot.lock_target = t



## The next enemy to the right of the current target, all the way round.
## If there's nobody else, it stays on the current one. Never returns null.
func _next_target() -> Combatant:
	var from := _flat_to(_target)
	var best: Combatant = _target   # nobody else found = keep this one
	var best_turn := INF
	for node in get_tree().get_nodes_in_group(&"combatants"):
		var c := node as Combatant
		if c == _target or not _can_target(c):
			continue
		var to := _flat_to(c)
		# How far we'd turn right to face him: 0 to a full circle (TAU).
		var turn := wrapf(atan2(from.x, from.z) - atan2(to.x, to.z), 0.0, TAU)
		if turn < best_turn:
			best_turn = turn
			best = c
	return best


## The flat direction and distance from us to a knight.
func _flat_to(c: Combatant) -> Vector3:
	var to := c.global_position - combatant.global_position
	to.y = 0.0
	return to


## Can we lock on to this knight? He must be a living enemy in range.
func _can_target(c: Combatant) -> bool:
	return c != combatant and c.is_alive() and c.team_id != combatant.team_id \
			and _flat_to(c).length() <= LOCK_RANGE
