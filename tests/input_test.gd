extends Node

@onready var health: HealthTest = $"../Health"


const ACTIONS: Array[StringName] = [
		&"move_forward", &"move_back", &"move_left", &"move_right",
	&"sprint", &"attack_light", &"attack_heavy", &"block",
	&"dodge", &"lock_on", &"pause",
]


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	print("input test ready")
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)


func _on_health_changed(current: int, maximum: int) -> void:
	print("HP: %d / %d" % [current, maximum])

func _on_died() -> void:
	print("Knight yields")


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	for action in ACTIONS:
		if Input.is_action_just_pressed(action):
			print("pressed:", action)
			if action == &"attack_light":
				health.take_damage(18)
