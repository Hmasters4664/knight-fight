extends Label3D

# Debug only: reaching into a sibling breaks our rules, which is fine for a test tool.
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var machine = get_parent().get_node("StateMachine")
	text = machine.initial_state.name
	machine.state_changed.connect(func(_from: StringName, to: StringName) -> void:
		text = to
	)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
