class_name StateMachine
extends Node

signal state_changed(from: StringName, to: StringName)
@export var initial_state: State
var current_state: State


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	for child in get_children():
		var state: State = child
		state.combatant = get_parent() as Combatant
		state.machine = self
	current_state = initial_state
	# Wait until the Combatant's own _ready has run.
	current_state.enter.call_deferred()


func transition(to: StringName, msg: Dictionary = {}) -> void:
	var next: State = get_node_or_null(NodePath(to))
	if next == null:
		push_error("State not found: %s" % to)
		return
	var from: StringName = current_state.name
	current_state.exit()
	current_state = next
	current_state.enter(msg)
	state_changed.emit(from, current_state.name)

func physics_update(delta: float) -> void:
	if current_state != null:
		current_state.physics_update(delta)