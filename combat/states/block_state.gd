class_name BlockState
extends State

var time_held := 0.0

# raises the guard and starts the parry window
func enter(_msg: Dictionary ={}) -> void:
	time_held = 0.0
	combatant.animation.blocking = true

## Lowers the guard

func exit() -> void:
	combatant.animation.blocking = false
	time_held = 0.0

## Updates the block state each physics frame, keeps the guard up while blocking, walking is slow
func physics_update(_delta: float) -> void:
	time_held += _delta
	combatant.movement.move(combatant.intent, _delta, 0.4)
	if not combatant.intent.block:
		machine.transition(&"Idle")


func in_parry_window() -> bool:
	return time_held <= combatant.weapon.parry_window
