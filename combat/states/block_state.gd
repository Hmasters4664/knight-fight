extends State


func physics_update(_delta: float) -> void:
	combatant.movement.move(combatant.intent, _delta, 0.4)
	if not combatant.intent.block:
		machine.transition(&"Idle")
