extends State


var still := CombatIntent.new() # an empty intent: no movement input

func physics_update(_delta: float) -> void:
	combatant.movement.move(still, _delta)
	# gravity only; no way out of this state
