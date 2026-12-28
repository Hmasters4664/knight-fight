class_name State
extends Node

var combatant: Combatant
var machine: StateMachine
var hands_free := false   # true = put the weapons away during this state

func enter(_message: Dictionary = {}) -> void:
	pass

func exit() -> void:
	pass

func physics_update(_delta: float) -> void:
	pass