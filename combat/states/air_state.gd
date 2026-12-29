extends ParkourState
## Jumping and falling. Hold Space near a wall or ledge to grab it.

@export var jump_speed: float = 5.0
@export var air_control: float = 8.0          # how fast you can steer, m/s per second
@export var safe_fall_speed: float = 12.0     # about a 7 m drop
@export var damage_per_speed: float = 6.0     # for each m/s above that

var _time := 0.0
var _grab_after := 0.25
var _air_speed := 0.0   # a running jump keeps its speed


## Starts a jump, a fall, or a push away from a wall.
func enter(msg: Dictionary = {}) -> void:
	_time = 0.0
	_grab_after = 0.25
	if msg.get("jump", false):
		combatant.velocity.y = jump_speed
	var flat := Vector2(combatant.velocity.x, combatant.velocity.z)
	_air_speed = maxf(combatant.movement.walk_speed, flat.length())
	if msg.has("push"):
		combatant.velocity += msg["push"]
		_grab_after = 0.6 # don't grab the wall we just left


## Falls, steers, grabs what's in reach while Space is held, and lands.
func physics_update(delta: float) -> void:
	_time += delta
	var body := combatant
	var intent := body.intent
	body.velocity.y -= combatant.movement.gravity * delta
	var wish: Vector3 = intent.move_dir * _air_speed
	body.velocity.x = move_toward(body.velocity.x, wish.x, air_control * delta)
	body.velocity.z = move_toward(body.velocity.z, wish.z, air_control * delta)
	if intent.use_face_yaw:
		body.model.rotation.y = intent.face_yaw   # first person
	elif intent.move_dir != Vector3.ZERO:
		body.movement.face_direction(intent.move_dir,delta)

	var fall_speed := -body.velocity.y
	body.move_and_slide()

	if intent.jump_held and _time > _grab_after and try_traverse():
		return

	if body.is_on_floor() and _time > 0.1:
		body.landed.emit(fall_speed)
		if fall_speed > safe_fall_speed:
			body.health.take_damage(roundi((fall_speed - safe_fall_speed) * damage_per_speed))
		if machine.current == self:
			machine.transition(&"Idle")
