class_name ViewStance
extends Node
## Camera moves on top of the eye position: crouching and leaning. Child of the rig.


const CROUCH_EYE := 1.0 # metres above the feet
const SLIDE_EYE := Vector3(0.0, 0.55, -0.45) # low, and leaning back behind the feet

@export var lean_distance: float = 0.45
@export var lean_roll_deg: float = 10.0
@export var slide_arm_deg: float = 80.0   # how far the sword arm comes forward in a slide
@export var fast_fov_boost: float = 9.0   # degrees wider at a sprint; 0 = off

var _lean := 0.0 # -1 = fully left, 1 = fully right
var _dip := 0.0 # metres the view is pushed down after a landing
var _dip_goal := 0.0
var _base_fov := 80.0

@onready var camera_rig := get_parent() as CameraRig


## Called by the rig every frame, right after it has put the camera at the eyes.
func apply(delta: float) -> void:
	if not camera_rig.first_person:
		return
	
	var body := camera_rig.get_parent() as Combatant
	var crouch := body.get_node_or_null(^"Crouch") as CrouchComponent
	if crouch:
		camera_rig.position.y = lerpf(camera_rig.position.y, CROUCH_EYE, crouch.blend)

	_apply_slide(body)
	_apply_lean(body, delta)
	_apply_speed(body, delta)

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


## Remembers the normal field of view, and listens for landings.
func _ready() -> void:
	await camera_rig.ready   # the rig's own variables are filled in after ours
	_base_fov = camera_rig.camera.fov
	(camera_rig.get_parent() as Combatant).landed.connect(_on_landed)


## Widens the view at a sprint, and lets the landing dip sink in and spring back.
func _apply_speed(body: Combatant, delta: float) -> void:
	var flat := Vector2(body.velocity.x, body.velocity.z).length()
	var fast := inverse_lerp(body.movement.walk_speed, body.movement.run_speed, flat)
	var wanted := _base_fov + fast_fov_boost * clampf(fast, 0.0, 1.0)
	camera_rig.camera.fov = lerpf(camera_rig.camera.fov, wanted, 1.0 - exp(-6.0 * delta))
	_dip = move_toward(_dip, _dip_goal, delta * 2.5)
	if _dip >= _dip_goal:
		_dip_goal = 0.0
	camera_rig.position.y -= _dip


## A harder landing pushes the view further down, up to 35 cm.
func _on_landed(fall_speed: float) -> void:
	_dip_goal = clampf(fall_speed * 0.025, 0.0, 0.35)


## In a slide you lie back: the eyes drop, and the sword arm swings forward to stay in view.
func _apply_slide(body: Combatant) -> void:
	# Squared: the eyes go down after the body and come up before it, never through the chest.
	var slide := body.animation.slide * body.animation.slide
	var eyes := Basis(Vector3.UP, camera_rig.rotation.y + PI) * SLIDE_EYE
	camera_rig.position = camera_rig.position.lerp(eyes, slide)
	camera_rig.aim_offset = -deg_to_rad(slide_arm_deg) * slide
