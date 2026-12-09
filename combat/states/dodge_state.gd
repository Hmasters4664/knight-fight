extends State


func enter(_msg: Dictionary = {}) -> void:
	machine.transition.call_deferred(&"Idle")
	# stub until day 13
