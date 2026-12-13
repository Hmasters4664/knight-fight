extends Label3D

var _state := ""
var _stamina := 0.0



# Debug only: reaching into a sibling breaks our rules, which is fine for a test tool.
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var machine = get_parent().get_node("StateMachine")
	var stamina_component = get_parent().get_node("Stamina") as StaminaComponent
	##text = machine.initial_state.name
	machine.state_changed.connect(func(_from: StringName, to: StringName) -> void:
		_state = to
		_refresh()
	)
	stamina_component.stamina_changed.connect(func(current: float, max: float) -> void:
		_stamina = current
		_refresh()
	)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _refresh() -> void:
	text = "%s | %d" % [_state, _stamina]