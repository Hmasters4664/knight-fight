extends State

@export var duration: float = 0.8
@export var active_start: float = 0.3
@export var active_end: float = 0.48

var time_passed: float = 0.0
var _heavy: bool = false

func enter(_msg: Dictionary = {}) -> void:
	time_passed = 0.0
	_heavy = _msg.get("heavy", false)
	combatant.animation.fire_action()

func exit() -> void:
	combatant.strikes.deactivate()  # always, even if we were interrupted

func physics_update(_delta: float) -> void:
	time_passed += _delta
	# speed_mult 0 roots the knight, but he can still turn to aim the swing.
	combatant.movement.move(combatant.intent, _delta, 0.0)
	var weapon := combatant.weapon
	if time_passed >= active_start and time_passed < active_end and not combatant.strikes.active:
		combatant.strikes.activate(weapon.heavy_damage if _heavy else weapon.light_damage)
	elif time_passed >= active_end and combatant.strikes.active:
		combatant.strikes.deactivate()	
	if time_passed >= duration:
		machine.transition(&"Idle")