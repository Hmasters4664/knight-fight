extends GroundedState


func physics_update(_delta: float) -> void:
	if try_start_action():
		return
	combatant.movement.move(combatant.intent, _delta)
	if combatant.intent.move_dir == Vector3.ZERO:
		machine.transition(&"Idle")
