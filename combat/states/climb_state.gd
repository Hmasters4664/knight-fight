extends ParkourState

@export var climb_speed: float = 1.6
@export var hold_distance: float = 0.5        # chest to surface
@export var stamina_moving: float = 8.0       # per second
@export var stamina_still: float = 3.0
@export var leap_cost: float = 15.0
@export_range(0.0, 60.0) var max_overhang_deg: float = 25.0

var _normal := Vector3.BACK
var _lost := 0.0
var _leap := 0.0
var _climb_hands: ClimbHands


## Puts the weapons away and takes hold of the wall.
func enter(msg: Dictionary = {}) -> void:
	hands_free = true
	combatant.set_hands_free(true) # now, before the hands take hold of the wall
	combatant.velocity = Vector3.ZERO
	_normal = msg.get("normal", -combatant.facing())
	_lost = 0.0
	_leap = 0.0
	_climb_hands = ClimbHands.new()
	_climb_hands.start(combatant.hands, combatant.sensor, combatant)


func exit() -> void:
	_climb_hands.stop()
	combatant.stand_upright()


## One step of climbing: check for a way off, read the wall, then move along it.
## input.y = vertical input from the player: positive for up, negative for down (W/S keys)
## input.x = horizontal input from the player: positive for right, negative for left (D/A keys)
func physics_update(delta: float) -> void:
	var body := combatant
	var intent := body.intent
	var input: Vector2 = intent.move_input
	var into: Vector3 = -_normal
	var right: Vector3 = into.cross(Vector3.UP).normalized()
	var up: Vector3 = right.cross(into).normalized()
	var chest: Vector3 = body.global_position + Vector3.UP * CHEST

	if intent.dodge or intent.crouch_pressed:
		machine.transition(&"Air", {"push": _normal * 1.0})
		return
	if intent.jump:
		if input.y < -0.3:
			machine.transition(&"Air", {"jump": true, "push": _normal * 4.0})
			return
		if body.stamina.try_spend(leap_cost):
			_leap = 0.35
	_leap = maxf(_leap- delta, 0.0)

	# Tired arms.
	body.stamina.drain((stamina_moving if input.length() > 0.1 else stamina_still) * delta)

	if body.stamina.value <= 0.0:
		machine.transition(&"Air")
		return

	# A way off: over the top, or back on the ground.
	if input.y > 0.1:
		var ledge : SurfaceSensor.Ledge = body.sensor.find_ledge(body.global_position, into, 0.3, 1.9)
		if ledge:
			if ledge.can_stand and ledge.height > 1.4 and try_hang(ledge.top.y, into):
				return
			if ledge.can_stand:
				go_onto(ledge, into)
			else:
				go_over(ledge, into,true)
			return
	if input.y < -0.1 and body.is_on_floor():
		machine.transition(&"Idle")
		return

	# Which surface are we on?
	var side: float = signf(input.x) if abs(input.x) > 0.3 else 0.0
	var wall: SurfaceSensor.Wall = null
	if side != 0.0: ## person is trying to move sideways along the wall
		wall = body.sensor.find_side_wall(chest, right * side)
	if wall == null: # if no side wall was found, try to find any wall in front
		wall = body.sensor.find_wall(chest, into, right, up) # fallback to finding any wall in front if no side wall is found
	if wall == null and side !=0.0: ## try to find a corner if no wall is found and the player is moving sideways
		var corner: SurfaceSensor.Wall = body.sensor.find_corner(chest, into, right * side)

		if corner:
			machine.transition(&"Traverse", {
				"kind": &"corner",
				"to": corner.point + corner.normal * hold_distance - Vector3.UP * CHEST,
				"bulge": (_normal + corner.normal) * 0.2,
				"hands_free": true,
				"next": &"Climb", "next_msg": {"normal": corner.normal}})
			return
	if wall == null:
		# Nothing there. Wait a moment, because rough rock has gaps.
		_lost += delta
		if _lost > 0.15:
			machine.transition(&"Air")
		return
	_lost = 0.0
	if wall.normal.y > SurfaceSensor.WALKABLE:
		machine.transition(&"Idle")
		return


	# Too much overhang: no further up.
	if _normal.y < -sin(deg_to_rad(max_overhang_deg)):
		input.y = minf(input.y, 0.0)


	# Move along the surface and keep our distance from it.
	var speed: float = climb_speed * (2.5 if _leap > 0.0 else 1.0)
	var gap: float = (chest - wall.point).dot(_normal) - hold_distance
	body.velocity = (right * input.x + up * input.y) * speed
	body.velocity -= _normal * clampf(gap * 8.0, -3.0, 3.0)
	body.move_and_slide()


	# Turn towards the average surface. Smoothing hides the bumps.
	_normal = _normal.slerp(wall.normal, 1.0 - exp(-8.0 * delta)).normalized()
	var lean := Basis(up.cross(into), up, into)
	body.model.global_basis = body.model.global_basis.orthonormalized().slerp(
			lean, 1.0 - exp(-10.0 * delta))
	_climb_hands.update(chest, into, right, up, body.velocity, delta)