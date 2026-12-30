extends ParkourState


const HANG := 1.85   # from the edge down to the feet
const HOLD := 0.42   # from the lip out to the body

@export var shimmy_speed: float = 1.0
@export var stamina_moving: float = 5.0   # per second
@export var stamina_still: float = 2.0

var _edge: SurfaceSensor.Edge
var _released := false   # W or S was let go since we arrived
var _lost := 0.0
var _climb_hands: ClimbHands


## Takes hold of the edge that msg gives us.
func enter(msg: Dictionary = {}) -> void:
	hands_free = true
	combatant.set_hands_free(true)
	combatant.velocity = Vector3.ZERO
	_edge = msg["edge"]
	_released = false
	_lost = 0.0
	_climb_hands = ClimbHands.new()
	_climb_hands.start(combatant.hands, combatant.sensor, combatant)


## Lets go with both hands.
func exit() -> void:
	_climb_hands.stop()


## One step of hanging: check the keys, then shimmy and stay under the lip.
func physics_update(delta: float) -> void:
	var body:= combatant
	var intent =  body.intent
	var input: Vector2 = intent.move_input
	var into: Vector3 = -_edge.normal
	var right: Vector3 = into.cross(Vector3.UP).normalized()

	if absf(input.y) < 0.3: ## pRESS S WHILE HANGIGN THEN YOUR RELEASE
		_released = true

	if intent.dodge or intent.crouch_pressed:
		machine.transition(&"Air", {"push": _edge.normal})
		return
	if intent.jump:
		if input.y < -0.3:
			machine.transition(&"Air", {"jump": true, "push": _edge.normal * 4.0})
		elif not _pull_up(into):
			machine.transition(&"Air", {"jump": true})   # hold Space to catch the next edge

		return

	body.stamina.drain((stamina_moving if absf(input.x) > 0.3 else stamina_still) * delta)

	if body.stamina.value <= 0.0:
		machine.transition(&"Air")
		return

	if _released and input.y > 0.6 and _pull_up(into):
		return
	if _released and input.y < -0.6 and _climb_down(into, right):
		return

	# Shimmy, but only where the edge continues.
	var at : Vector3 = Vector3(body.global_position.x, _edge.point.y, body.global_position.z)
	var side: float = signf(input.x) if absf(input.x) > 0.3 else 0.0
	var move := 0.0
	if side != 0.0:
		if _turn_corner(at, into, right * side):
			return
		if body.sensor.find_edge(at + right * side * 0.35, into):
			move = side * shimmy_speed

	var edge: SurfaceSensor.Edge = body.sensor.find_edge(at, into)
	if edge == null:
		_lost += delta
		if _lost > 0.15:
			machine.transition(&"Air")
		return

	_lost = 0.0
	edge.normal = _edge.normal.slerp(edge.normal, 1.0 - exp(-8.0 * delta)).normalized()
	_edge = edge

	# Stay below the lip, at arm's length, while moving sideways. 
	var wanted: Vector3 = edge.point + edge.normal * HOLD - Vector3.UP * HANG
	var pull: Vector3 = (wanted - body.global_position).slide(right) * 8.0
	body.velocity = right * move + pull.limit_length(3.0)
	body.move_and_slide()
	body.movement.face_direction(-edge.normal, delta)
	_climb_hands.update_on_edge(edge, right, body.velocity, delta)


## Climbs onto or over the edge. false = there's no room.
func _pull_up(into: Vector3) -> bool:
	var ledge: SurfaceSensor.Ledge = combatant.sensor.find_ledge(combatant.global_position,into,1.4,2.4)
	if ledge == null:
		return false
	# Additional logic to climb onto the ledge would go here.
	if ledge.can_stand:
		go_onto(ledge, into)
	else:
		go_over(ledge, into, true)
	return true

## Goes back to climbing the wall below. false = it can't be climbed.
func _climb_down(into: Vector3, right: Vector3) -> bool:
	var chest: Vector3 = combatant.global_position + Vector3.UP * CHEST
	var wall: SurfaceSensor.Wall = combatant.sensor.find_wall(chest, into, right, Vector3.UP)
	if wall == null or wall.normal.y > SurfaceSensor.WALKABLE:
		return false
	machine.transition(&"Climb", {"normal": wall.normal})
	return true


# Inside corners turn towards us; outside corners turn away. Both need an edge to hold.
func _turn_corner(at: Vector3, into: Vector3, side: Vector3) -> bool:
	var sensor: SurfaceSensor = combatant.sensor
	var low: Vector3 = at - Vector3.UP * 0.1
	var wall : SurfaceSensor.Wall = sensor.find_side_wall(low, side, sensor.solid_mask)
	var bulge := Vector3.ZERO
	if wall == null:
		if sensor.find_edge(at + side * 0.35, into):
			return false   # the edge goes straight on
		wall = sensor.find_corner(low, into, side, sensor.solid_mask)
		if wall == null:
			return false
		bulge = (_edge.normal + wall.normal) * 0.2
	var flat := Vector3(wall.normal.x, 0.0, wall.normal.z).normalized()
	var next_at := Vector3(wall.point.x, at.y, wall.point.z) + flat * HOLD
	var next_edge: SurfaceSensor.Edge = sensor.find_edge(next_at, -flat)

	if next_edge == null:
		return false
	
	machine.transition(&"Traverse", {
			"kind": &"corner", "bulge": bulge, "hands_free": true,
			"to": Vector3(next_at.x, next_edge.point.y - HANG, next_at.z),
			"next": &"Hang", "next_msg": {"edge": next_edge}})
	return true