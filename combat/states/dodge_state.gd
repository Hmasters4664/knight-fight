extends State

@export var duration: float = 0.5
@export var speed: float = 7.0
@export var iframe_start: float = 0.05
@export var iframe_end: float = 0.30

var _dir := Vector3.ZERO
var _elapsed := 0.0

## Picks the roll direction and plays the clip.
func enter(_msg: Dictionary = {}) -> void:
	_elapsed = 0.0
	var intent := combatant.intent
	if intent.move_dir != Vector3.ZERO:
		_dir = intent.move_dir
	else:
		_dir = -combatant.model.global_basis.z.normalized() # no input: backstep

	combatant.model.rotation.y = atan2(_dir.x, _dir.z) # roll the way we're going
	combatant.animation.play_action(combatant.animation.dodge_clip)


## Makes sure the knight can be hit again.
func exit() -> void:
	combatant.hurtbox.set_deferred("monitorable", true)
		

## Moves the roll along. Between iframe_start and iframe_end, nothing can hit us.
func physics_update(delta: float) -> void:
	_elapsed += delta
	var invulnerable := _elapsed >= iframe_start and _elapsed <= iframe_end
	combatant.hurtbox.set_deferred("monitorable", not invulnerable)
	combatant.movement.move_direction(_dir, speed, delta)
	if _elapsed >= duration:
		machine.transition.call_deferred(&"Idle")

	