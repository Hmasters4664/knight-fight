class_name ClimbHands
extends RefCounted
## Plants both hands on real points of a surface or an edge, one at a time.

const SIDES: Array[String] = ["Right", "Left"]
const SPREAD := 0.28        # sideways from the chest
const HEIGHT := 0.45        # above the chest
const STEP := 0.35          # how far a hand may trail before it moves
const GRIP_RADIUS := 0.06   # how curled the fingers are

var _hands: HandRig
var _sensor: SurfaceSensor
var _targets: Dictionary = {}   # side -> Node3D the hand reaches for
var _goals: Dictionary = {}     # side -> Transform3D of its hold
var _moving := ""               # the hand that is moving now

## Creates one target per hand. The hands reach for them once they find a hold.
func start(hands: HandRig, sensor: SurfaceSensor, holder: Node) -> void:
	_hands = hands
	_sensor = sensor
	for side in SIDES:
		var target := Node3D.new()
		target.top_level = true   # stays in the world when the body moves
		holder.add_child(target)
		_targets[side] = target

## Climbing: palms on the surface, fingers up.
func update(chest: Vector3, into: Vector3, right: Vector3, up: Vector3,
		velocity: Vector3, delta: float) -> void:
	for side in SIDES:
		var sideways: float = SPREAD if side == "Right" else -SPREAD
		# Aim a little ahead, in the direction we're climbing.
		var ideal: Vector3 = chest + right * sideways + up * HEIGHT + velocity.slide(into) * 0.15
		if _needs_hold(side, ideal, into):
			var hit: Dictionary = _sensor.find_hold(ideal, into)
			if not hit.is_empty():
				_plant(side, _hand_frame(side, hit.position, hit.normal, up))
		_move_hand(side, delta)

## Hanging: palms on top of the lip, fingers pointing over it.
func update_on_edge(edge: SurfaceSensor.Edge, right: Vector3, velocity: Vector3, delta: float) -> void:
	var into: Vector3 = -edge.normal
	for side in SIDES:
		var sideways: float = SPREAD if side == "Right" else -SPREAD
		var ideal: Vector3 = edge.point + right * (sideways + velocity.dot(right) * 0.15)
		if _needs_hold(side, ideal, into):
			var lip: SurfaceSensor.Edge = _sensor.find_edge(ideal - into * 0.4, into)
			if lip:
				_plant(side, _hand_frame(side, lip.point + into * 0.06, Vector3.UP, into))
		_move_hand(side, delta)

## Releases both hands and removes their targets.
func stop() -> void:
	for side in SIDES:
		_hands.release(side)
		_targets[side].queue_free()
	_targets.clear()
	_goals.clear()

## Should this hand look for a new hold? Never while the other one is moving.
func _needs_hold(side: String, ideal: Vector3, into: Vector3) -> bool:
	if not _goals.has(side):
		return true
	var hold: Transform3D = _goals[side]
	return _moving == "" and (ideal - hold.origin).slide(into).length() > STEP

## Gives a hand its next hold.
func _plant(side: String, goal: Transform3D) -> void:
	var is_first: bool = not _goals.has(side)
	_goals[side] = goal
	if is_first:
		var target: Node3D = _targets[side]
		target.global_transform = goal
		_hands.reach(side, target, GRIP_RADIUS)
	else:
		_moving = side

## Glides a hand towards its hold, a little each frame.
func _move_hand(side: String, delta: float) -> void:
	if not _goals.has(side):
		return
	var goal: Transform3D = _goals[side]
	var target: Node3D = _targets[side]
	target.global_transform = target.global_transform.interpolate_with(
			goal, 1.0 - exp(-14.0 * delta))
	if _moving == side and target.global_position.distance_to(goal.origin) < 0.03:
		_moving = ""

# Same axes as a Grip marker: +Z along the fingers, +Y to the thumb.
# `along` is where the fingers point: up a wall, or over a lip.
func _hand_frame(side: String, point: Vector3, normal: Vector3, along: Vector3) -> Transform3D:
	var fingers: Vector3 = along.slide(normal).normalized()
	var to_right: Vector3 = (-normal).cross(fingers)
	var thumb: Vector3 = -to_right if side == "Right" else to_right
	# Slightly inside the surface, so the palm rests on it.
	return Transform3D(Basis(thumb.cross(fingers), thumb, fingers), point - normal * 0.05)