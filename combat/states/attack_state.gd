extends State

@export var duration: float = 0.8
var time_left: float = 0.0

func enter(_msg: Dictionary = {}) -> void:
	time_left = duration
	combatant.animation.fire_action()

func physics_update(_delta: float) -> void:
	time_left -= _delta
	# speed_mult 0 roots the knight, but he can still turn to aim the swing.
	combatant.movement.move(combatant.intent, _delta, 0.0)
	if time_left <= 0.0:
		machine.transition(&"Idle")