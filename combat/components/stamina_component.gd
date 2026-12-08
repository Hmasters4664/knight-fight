class_name StaminaComponent
extends Node

signal stamina_changed(current: float, maximum: float)
signal exhausted

@export var max_stamina: float = 100.0
@export var regen_per_second: float = 15.0
@export var regen_delay: float = 0.8 # pause after spending before regen starts
var stamina: float
var delay_timer: float = 0.0


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	stamina = max_stamina


func spend(amount: float) -> bool:
	if stamina < amount:
		return false
	_set_value(stamina - amount)
	delay_timer = regen_delay
	return true

func drain(amount: float) -> void:
	_set_value(stamina - amount)
	delay_timer = regen_delay
	if stamina <= 0.0:
		exhausted.emit()

func _set_value(value: float) -> void:
	stamina = clampf(value, 0.0, max_stamina)
	stamina_changed.emit(stamina, max_stamina)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	if delay_timer > 0.0:
		delay_timer -= delta
	elif stamina < max_stamina:
		_set_value(stamina + regen_per_second * delta)
