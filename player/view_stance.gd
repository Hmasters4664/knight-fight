class_name ViewStance
extends Node
## Camera moves on top of the eye position: crouching and leaning. Child of the rig.


const CROUCH_EYE := 1.0 # metres above the feet

@export var lean_distance: float = 0.45
@export var lean_roll_deg: float = 10.0

var _lean := 0.0 # -1 = fully left, 1 = fully right

@onready var camera_rig := get_parent() as CameraRig


## Called by the rig every frame, right after it has put the camera at the eyes.
func apply(delta: float) -> void:
	if not camera_rig.first_person:
		return
	
	var body := camera_rig.get_parent() as Combatant
	var crouch := body.get_node_or_null(^"Crouch") as CrouchComponent
	if crouch:
		camera_rig.position.y = lerpf(camera_rig.position.y, CROUCH_EYE, crouch.blend)

	_apply_lean(body, delta)

## Slides the view sideways and rolls it, as far as the wall beside us allows.
func _apply_lean(body: Combatant, delta: float) -> void:
	## hands_free prevents leaning when climbing or performing other actions that require both hands, will not affect when walking around with/without wepon
	## wish is the desired lean direction, -1 = left, 1 = right
	var wish : float = 0.0 if body.state_machine.current.hands_free else body.intent.lean
	if wish != 0.0:
		wish *= _room_beside(body, camera_rig.global_basis.x * signf(wish))
	_lean = move_toward(_lean, wish, delta * 5.0)
	camera_rig.position += camera_rig.basis.x * _lean * lean_distance
	camera_rig.rotation.z = -deg_to_rad(lean_roll_deg) * _lean


## 1.0 = room for a full lean, 0.0 = a wall right next to the head.
func _room_beside(body: Combatant, side: Vector3) -> float:
	var from:= camera_rig.global_position
	var query = PhysicsRayQueryParameters3D.create(from,from+ side* (lean_distance + 0.2),1)
	query.exclude = [body.get_rid()]
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return 1.0
	return clampf((from.distance_to(hit.position)-0.2) / lean_distance, 0.0, 1.0)