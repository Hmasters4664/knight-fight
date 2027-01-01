class_name CrouchComponent
extends Node
## Lowers the whole body: a shorter capsule and hurtbox, slower steps, lower eyes.

const STAND_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.1
const LOOK_AHEAD := 0.45
const CRAWL_HEIGHT := 0.75

@export var speed_mult: float = 0.55
@export var crawl_speed_mult: float = 0.6   # on top of speed_mult

var crawl_blend := 0.0   # 0 = crouched, 1 = flat; the camera reads this
var _height := STAND_HEIGHT

var crouched := false
var blend := 0.0   # 0 = standing, 1 = fully down; the camera and the animation read this
var _shapes: Array[CollisionShape3D] = []


@onready var body := get_parent() as Combatant

## Takes our own copies of the two capsules, so crouching doesn't shrink every knight.
func _ready() -> void:
	for path: NodePath in [^"CollisionShape3D", ^"Hurtbox/CollisionShape3D"]:
		var node := body.get_node(path) as CollisionShape3D
		node.shape = node.shape.duplicate()
		_shapes.append(node)

## Lets the keys decide, then moves smoothly between the two heights.
func _physics_process(delta: float) -> void:
	if not body.state_machine.current.locks_crouch:
		_read_keys(body.intent)
	_update_crawl()
	blend = move_toward(blend, 1.0 if crouched else 0.0, delta * 6.0)
	crawl_blend = move_toward( crawl_blend, 1.0 if body.crawling else 0.0, delta * 6.0)
	body.animation.crouch = blend

## Crouches or stands. Standing up needs room above the head.
func set_crouched(on: bool) -> void:
	if on == crouched or (not on and not has_headroom()):
		return
	crouched = on
	_set_height(CROUCH_HEIGHT if on else STAND_HEIGHT)
	body.movement.set_speed_mult(&"crouch", speed_mult if on else 1.0)

## Would the body still fit if it stood up now?
func has_headroom() -> bool:
	return not body.test_move(body.global_transform, Vector3.UP * (STAND_HEIGHT - _height))

## Jumping and sprinting stand us up; the crouch key toggles.
func _read_keys(intent: CombatIntent) -> void:
	if intent.jump or (intent.sprint and intent.move_dir != Vector3.ZERO and body.is_on_floor()):
		set_crouched(false)
	elif intent.crouch_pressed and body.is_on_floor():
		set_crouched(not crouched)


## Lies down when only that fits, and gets up again as soon as there's room to crouch.
func _update_crawl() -> void:
	var low := false
	if crouched:
		var here := body.global_position
		var ahead := here + body.intent.move_dir * LOOK_AHEAD
		var gap_ahead := not _fits(CROUCH_HEIGHT, ahead) and _fits(CRAWL_HEIGHT, ahead)
		low = gap_ahead or (body.crawling and not _fits(CROUCH_HEIGHT, here))
	if low == body.crawling:
		return
	body.crawling = low
	if crouched:
		_set_height(CRAWL_HEIGHT if low else CROUCH_HEIGHT)
	body.movement.set_speed_mult(&"crawl", crawl_speed_mult if low else 1.0)

## Changes both capsules and keeps their bottoms at the feet.
func _set_height(height: float) -> void:
	_height = height
	for node in _shapes:
		var capsule := node.shape as CapsuleShape3D
		capsule.height = maxf(height, capsule.radius * 2.0)
		# never shorter than it's wide
		node.position.y = capsule.height * 0.5


func _fits(height: float, feet: Vector3) -> bool:
	var capsule := CapsuleShape3D.new()
	capsule.height = height -0.06
	capsule.radius = 0.32
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * (height * 0.5 + 0.03 ))
	query.collision_mask = body.collision_mask
	query.exclude = [body.get_rid()]
	return body.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

