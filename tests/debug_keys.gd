extends Node

@export var knight: Combatant
@export var dummy: Combatant

const LOADOUTS: Array[WeaponData] = [
	preload("res://data/sword_shield.tres"),
	preload("res://data/mace_shield.tres"),
	preload("res://data/longsword.tres"),
	preload("res://data/twin_swords.tres")
]

func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	match key.keycode:
		KEY_T: knight.state_machine.transition(&"Stagger", {"duration": 1.0})
		KEY_K: knight.state_machine.transition(&"Dead")
		KEY_R: knight.state_machine.transition(&"Idle")
		KEY_1: knight.equip(LOADOUTS[0])
		KEY_2: knight.equip(LOADOUTS[1])
		KEY_3: knight.equip(LOADOUTS[2])
		KEY_4: knight.equip(LOADOUTS[3])
		KEY_B: (dummy.controller as IdleController).hold_block = not (dummy.controller as IdleController).hold_block
		KEY_N: (dummy.controller as IdleController).attack_every = 0.0 if (dummy.controller as IdleController).attack_every > 0.0 else 2.0
