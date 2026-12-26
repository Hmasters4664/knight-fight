extends GPUParticles3D


## Gives this burst of sparks its own colour.
func set_color(color: Color) -> void:
	process_material = process_material.duplicate() # our own copy, again
	(process_material as ParticleProcessMaterial).color = color



## Plays the burst once, then removes itself.
func _ready() -> void:
	emitting = true
	finished.connect(queue_free)