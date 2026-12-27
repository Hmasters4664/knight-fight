class_name StaminaComponent
extends Node

signal changed(current: float, maximum: float)
signal exhausted

@export var max_stamina: float = 100.0
@export var regen_per_second: float = 15.0
@export var regen_delay: float = 0.8 # pause after spending before regen starts
var value: float
var delay_timer: float = 0.0


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	value = max_stamina


func try_spend(amount: float) -> bool:
	if value < amount:
		return false
	_set_value(value - amount)
	delay_timer = regen_delay
	return true

func drain(amount: float) -> void:
	_set_value(value - amount)
	delay_timer = regen_delay
	if value <= 0.0:
		exhausted.emit()

func _set_value(new_value: float) -> void:
	value = clampf(new_value, 0.0, max_stamina)
	changed.emit(value, max_stamina)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	if delay_timer > 0.0:
		delay_timer -= delta
	elif value < max_stamina:
		_set_value(value + regen_per_second * delta)
