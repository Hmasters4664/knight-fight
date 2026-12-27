class_name GroundedState
extends State





func try_start_action() -> bool:
	if combatant.weapon == null:
		return false
	var intent := combatant.intent
	if intent.attack_light or intent.attack_heavy:
		var weapon := combatant.weapon
		var cost := weapon.stamina_heavy if intent.attack_heavy else weapon.stamina_light
		if combatant.stamina.try_spend(cost):
			machine.transition(&"Attack", {"heavy": intent.attack_heavy})
			return true
	if intent.dodge and combatant.stamina.try_spend(20.0):
		machine.transition(&"Dodge")
		return true
	if intent.block:
		machine.transition(&"Block")
		return true

	return false
