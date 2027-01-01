extends State

@export var duration: float = 0.6
var time_left: float = 0.0
var still := CombatIntent.new() # an empty intent: no movement input


func enter(_msg: Dictionary = {}) -> void:
	time_left = _msg.get("duration", duration)
	combatant.animation.play_action(combatant.animation.hit_clip)

func physics_update(_delta: float) -> void:
	time_left -= _delta
	combatant.movement.move(still, _delta)
	if time_left <= 0.0:
		machine.transition(&"Idle")


## The opening is over.
func exit() -> void:
	combatant.exposed = 1.0