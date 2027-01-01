class_name ManaComponent
extends Node

signal changed(current: int, maximum: int)
@export var max_mana: float = 100.0
@export var regen_per_second: float = 8.0
@export var regen_delay: float = 1.5
@export var regen_amount: float = 20.0   ## how much comes back by itself after a spell

var value: float
var _delay_left := 0.0
var _regen_to := 0.0


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	value = max_mana


## Pays for a spell. Returns false, and takes nothing, if there isn't enough.
func try_spend(amount: float) -> bool:
	if value < amount:
		return false
	_set_value(value - amount)
	_delay_left = regen_delay
	_regen_to = minf(value + regen_amount, max_mana)
	_delay_left = regen_delay
	return true

## Adds mana, for example from a potion.
func restore(amount: float) -> void:
	_set_value(value + amount)

## Waits, then refills as far as _regen_to.
func _physics_process(delta: float) -> void:
	if _delay_left > 0.0:
		_delay_left -= delta
	elif value < _regen_to:
		_set_value(value + regen_per_second * delta)
	

func _set_value(new_value: float) -> void:
	value = clampf(new_value, 0.0, max_mana)
	changed.emit(value,max_mana)