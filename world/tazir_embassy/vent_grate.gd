extends AnimatableBody3D
## A floor grate over a vent. Use it to slide it aside or back, from above or from inside the duct.

const INTERACTABLE := preload("res://interaction/interactable.gd")

@export var slide: Vector3 = Vector3(1.25, 0.0, 0.0)
@export var noise_radius: float = 4.0

var is_open := false
var _closed := Vector3.ZERO
var _tween: Tween
var _use: Interactable


func _ready() -> void:
	_closed = position
	_use = INTERACTABLE.new() as Interactable
	_use.prompt = "Open vent"
	add_child(_use)
	_use.interacted.connect(func(_by: Combatant) -> void: set_open(not is_open))


## Slides the grate aside (true) or back over the hole (false).
func set_open(on: bool) -> void:
	if on == is_open:
		return
	is_open = on
	var target: Vector3 = _closed + (slide + Vector3.UP * 0.05 if on else Vector3.ZERO)
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, "position", target, 0.35).set_trans(Tween.TRANS_SINE)
	GameEvents.make_noise(global_position, noise_radius, self)
	_use.prompt = "Close vent" if on else "Open vent"
