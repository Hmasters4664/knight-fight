extends MeshInstance3D

@export var spin_speed: float = 1.5
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	print("Capsule ready at position:", position)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	rotate_y(spin_speed * delta)
