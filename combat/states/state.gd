class_name State
extends Node

var combatant: Combatant
var machine: StateMachine
var hands_free := false   # true = put the weapons away during this state
var locks_crouch := false  # true = this state decides about crouching, not the key

func enter(_message: Dictionary = {}) -> void:
	pass

func exit() -> void:
	pass

func physics_update(_delta: float) -> void:
	pass