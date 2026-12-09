extends GroundedState


# Called when the node enters the scene tree for the first time.
func physics_update(_delta: float) -> void:
	if try_start_action():
		return
	combatant.movement.move(combatant.intent, _delta)
	if combatant.intent.move_dir != Vector3.ZERO:
		machine.transition(&"Move")
