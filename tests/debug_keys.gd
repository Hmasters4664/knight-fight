extends Node

@export var knight: Combatant

func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	match key.keycode:
		KEY_T: knight.state_machine.transition(&"Stagger", {"duration": 1.0})
		KEY_K: knight.state_machine.transition(&"Dead")
		KEY_R: knight.state_machine.transition(&"Idle")