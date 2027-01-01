class_name SurfaceSensor
extends Node3D
## Finds walls, ledges and corners around a character. Direct child of the body.
##
## The "eyes" of the parkour system. It never moves the character: the climb, hang
## and parkour states ask it what is nearby, and then decide what to do.
## It works by casting rays into the physics world. Each find_* function returns a
## small result object, or null (find_hold: an empty Dictionary) if nothing suits.
##
## Words used for the parameters:
##   chest / feet  world position to measure from
##   into          direction towards the wall
##   right / up    the character's right and up directions
##   side          direction to look sideways (right, or -right for left)
##   mask          physics layers the ray can hit

## Result of a wall search: where the surface is and which way it faces.
class Wall:
	var point: Vector3    # average point on the surface
	var normal: Vector3   # average direction out of the surface

## Result of find_ledge(): a top edge, and whether we can stand on it or vault it.
class Ledge:
	# The point found on top of the ledge
	var top: Vector3
	var height: float         # above the feet
	# True if the top is flat enough and the body fits there
	var can_stand := false
	# Where the feet go; only set when can_stand is true
	var stand_point: Vector3
	# True if there is lower ground with room for the body on the far side
	var can_vault := false
	var vault_point: Vector3  # the ground on the far side

## Result of find_edge(): the lip that a hanging character holds.
class Edge:
	var point: Vector3    # on the lip, right in front of us
	var normal: Vector3   # flat, pointing away from the wall

@export_flags_3d_physics var solid_mask: int = 1    ## layer 1, World
@export_flags_3d_physics var climb_mask: int = 64   ## layer 7, Climbable
## How far ahead the rays look, in metres
@export var reach: float = 1.0
## Width of the character (radius), used by _fits() to check for free space
@export var body_radius: float = 0.35
## Height of the character, used by _fits() to check for free space
@export var body_height: float = 1.8

const WALKABLE := 0.7   # normal.y above this = flat enough to stand on (45 degrees)

# The character that owns this sensor. Our rays ignore it, so we never detect ourselves.
@onready var _body: CollisionObject3D = get_parent() as CollisionObject3D

## The surface ahead, averaged over a 3 x 3 grid of rays. null = no wall.
## Used for climbing, so it only sees climb_mask. Averaging several rays smooths out
## bumpy rock, and at least 3 of the 9 must hit for it to count as a wall.
func find_wall(chest: Vector3, into: Vector3, right: Vector3, up: Vector3) -> Wall:
	var points:= Vector3.ZERO
	var normals := Vector3.ZERO
	var hit_count := 0

	# Each ray starts 0.2 m behind the chest, so it still works when pressed against the wall.
	for x: float in [-0.25, 0.0, 0.25]:
		for y: float in [-0.5, 0.0, 0.4]:
			var from: Vector3 = chest + right * x + up * y - into * 0.2
			var hit: Dictionary = _ray(from, from + into * (reach + 0.2), climb_mask)
			if not hit.is_empty():
				points += hit.position
				normals += hit.normal
				hit_count += 1

	if hit_count < 3:
		return null

	return _wall(points / hit_count, normals.normalized())



## A wall beside us that turns towards us (an inside corner).
## Casts one ray 0.65 m sideways. The surface must face back towards us (within about
## 53 degrees), otherwise it is ignored. mask = 0 means "use climb_mask".
func find_side_wall(chest: Vector3, side: Vector3, mask: int = 0) -> Wall:
	var hit: Dictionary = _ray(chest, chest + side * 0.65, mask if mask != 0 else climb_mask)
	if hit.is_empty() or hit.normal.dot(-side) < 0.6:
		return null
	return _wall(hit.position, hit.normal)


## The wall round an outside corner: look back at it from past the edge.
## Casts from a point 0.9 m to the side and 0.9 m forward, back towards us, to hit the
## face hidden around the corner. mask = 0 means "use climb_mask".
func find_corner(chest: Vector3, into: Vector3, side: Vector3, mask: int = 0) -> Wall:
	# Something solid is in the way at the side, so we can't go round.
	if not _ray(chest, chest + side * 0.9, solid_mask).is_empty():
		return null
	var from: Vector3 = chest + side * 0.9 + into * 0.9
	var hit: Dictionary = _ray(from, from - side * 1.3,  mask if mask != 0 else climb_mask)
	# The face must point roughly to the side we are moving towards.
	if hit.is_empty() or hit.normal.dot(side) < 0.3:
		return null
	return _wall(hit.position, hit.normal)

## One hand-hold near a point. Empty = nothing to hold there.
## Casts one ray into the wall and returns Godot's raw hit (position, normal, ...).
## Only sees climb_mask.
func find_hold(near: Vector3, into: Vector3) -> Dictionary:
	return _ray(near - into * 0.1, near + into * reach, climb_mask)


## The lip in front of a hanging body. `at` is above the feet, at the height of the edge.
## Checks three spots side by side (left, middle, right) and averages them.
## At least 2 must find a lip, otherwise it returns null.
func find_edge(at: Vector3, into: Vector3) -> Edge:
	# Flatten the direction, so looking up or down doesn't tilt the rays.
	var ahead:= Vector3(into.x,0.0, into.z).normalized()
	var right : Vector3 = ahead.cross(Vector3.UP)
	var points := Vector3.ZERO
	var normals := Vector3.ZERO
	var hit_count := 0

	for x: float in [-0.2, 0.0, 0.2]:
		# Find the front, just under the lip...
		var from: Vector3 = at + right * x - Vector3.UP * 0.1
		var front: Dictionary = _ray(from, from + ahead * reach , solid_mask)
		if front.is_empty() or front.normal.y > WALKABLE:
			continue
		# ...then look down onto the top, just behind it.
		var over: Vector3 = front.position + ahead * 0.1
		var top: Dictionary = _ray(over + Vector3.UP * 0.5, over - Vector3.UP * 0.25, solid_mask) 
		if top.is_empty() or top.normal.y < WALKABLE:
			continue
		# The lip = the front's x and z, with the top's height.
		points += Vector3(front.position.x, top.position.y, front.position.z)
		normals += Vector3(front.normal.x, 0.0, front.normal.z).normalized()
		hit_count += 1

	if hit_count < 2:
		return null

	var edge := Edge.new()
	edge.point = points / hit_count
	edge.normal = normals.normalized()
	return edge

## An edge ahead, between min_height and max_height above the feet. null = none.
## any_edge: also return one that's too narrow to stand on, for hanging.
## Steps: 1) find the front of the obstacle, 2) find its top, 3) check if we can
## stand on it, 4) check if we can vault to the ground behind it.
func find_ledge(feet: Vector3, into: Vector3, min_height: float, max_height: float, any_edge: bool = false) -> Ledge:
	var ahead := Vector3(into.x, 0.0, into.z).normalized()
	var nearest := INF
	# Cast forward at several heights, and keep the distance to the closest hit.
	for h: float in [0.25, 0.6, 1.0, 1.4, 1.8]:
		var from: Vector3 = feet + Vector3.UP * h
		var front: Dictionary = _ray(from, from + ahead * reach, solid_mask)
		if not front.is_empty():
			nearest = minf(nearest, from.distance_to(front.position))
	if nearest == INF:
		return null

	# Look straight down just past the front. Rock can slope, so try a little deeper too.
	var top: Dictionary = {}
	for depth: float in [0.15,0.4,0.7]:
		var over : Vector3 = feet + ahead * (nearest + depth)
		top = _ray(over + Vector3.UP * (max_height + 0.05), over + Vector3.UP * min_height, solid_mask)
		if not top.is_empty() and top.normal.y > WALKABLE:
			break
		top = {}
	if top.is_empty():
		return null
	var ledge := Ledge.new()
	ledge.top = top.position
	ledge.height = top.position.y - feet.y
	# Room to stand on it?
	var deeper: Vector3 = ledge.top + ahead * 0.35
	var stand: Dictionary = _ray(deeper + Vector3.UP * 0.5, deeper - Vector3.UP * 0.3, solid_mask)
	if not stand.is_empty() and stand.normal.y > WALKABLE and _fits(stand.position):
		ledge.can_stand = true
		ledge.stand_point = stand.position
	# Ground on the far side?
	var beyond: Vector3 = ledge.top + ahead * 0.9
	var far: Dictionary = _ray(beyond + Vector3.UP * 0.3, beyond - Vector3.UP * (ledge.height + 1.2), solid_mask)
	if not far.is_empty() and ledge.top.y - far.position.y > 0.4 and _fits(far.position):
		ledge.can_vault = true
		ledge.vault_point = far.position
	# Too narrow to stand on and no way over: only useful if the caller accepts any edge.
	return ledge if any_edge or ledge.can_stand or ledge.can_vault else null

		

## Packs a point and a direction into a Wall.
func _wall(point: Vector3, normal: Vector3) -> Wall:
	var w := Wall.new()
	w.point = point
	w.normal = normal
	return w


## Casts one ray that ignores our own body. Empty = it hit nothing.
## Otherwise it holds the hit details, such as position and normal.
func _ray(from: Vector3, to: Vector3, mask: int) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, mask)
	query.exclude = [_body.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query)


## Would the whole body fit, standing here?
## Places a capsule, slightly smaller than the body, at this spot and checks that it
## touches nothing in solid_mask. It is raised a little so the floor doesn't count.
func _fits(feet: Vector3) -> bool:
	var capsule := CapsuleShape3D.new()
	capsule.radius = body_radius * 0.9
	capsule.height = body_height - 0.1
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * (body_height * 0.5 + 0.1))
	query.collision_mask = solid_mask
	query.exclude = [_body.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()