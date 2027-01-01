class_name GroundedState
extends ParkourState


var _off_floor := 0.0

## Starts whatever the intent asks for. true = we changed state.
func try_start_action() -> bool:
	var intent := combatant.intent
	# Walked off an edge? A short grace period ignores small steps.
	if not combatant.is_on_floor():
		_off_floor += get_physics_process_delta_time()
		if _off_floor > 0.15:
			_off_floor = 0.0
			machine.transition(&"Air")
			return true
	else:
		_off_floor = 0.0

	# If crawling, we can't jump or stand up
	if combatant.crawling:
		return false

	if intent.jump:
		if not try_traverse():
			machine.transition(&"Air", {"jump": true})
		return true

	if intent.crouch_pressed and intent.sprint and intent.move_dir != Vector3.ZERO:
		machine.transition(&"Slide")
		return true

	if intent.dodge and combatant.stamina.try_spend(20.0):
		machine.transition(&"Dodge")
		return true

	if combatant.weapon == null:
		return false

	if combatant.hands_busy:
		return false
		
	if intent.attack_light or intent.attack_heavy:
		var weapon := combatant.weapon
		var cost := weapon.stamina_heavy if intent.attack_heavy else weapon.stamina_light
		if combatant.stamina.try_spend(cost):
			machine.transition(&"Attack", {"heavy": intent.attack_heavy})
			return true

	if intent.block:
		machine.transition(&"Block")
		return true

	return false


