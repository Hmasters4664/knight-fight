class_name Controller
extends Node

var combatant: Combatant
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	combatant = get_parent() as Combatant


# Called every frame. 'delta' is the elapsed time since the previous frame.
func update_intent(_intent: CombatIntent, _delta: float) -> void:
	pass
