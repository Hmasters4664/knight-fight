extends State


var still := CombatIntent.new() # an empty intent: no movement input

func physics_update(_delta: float) -> void:
	combatant.movement.move(still, _delta)
	# gravity only; no way out of this state

func enter(_msg: Dictionary = {}) -> void:
	combatant.strikes.deactivate()
	create_tween().tween_property(combatant.model, "position:y", -0.6, 0.4)