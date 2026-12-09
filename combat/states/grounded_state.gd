class_name GroundedState
extends State


func try_start_action() -> bool:
	var intent := combatant.intent
	if intent.attack_light or intent.attack_heavy:
		machine.transition(&"Attack", {"heavy": intent.attack_heavy})
		return true
	if intent.dodge:
		machine.transition(&"Dodge")
		return true
	if intent.block:
		machine.transition(&"Block")
		return true

	return false