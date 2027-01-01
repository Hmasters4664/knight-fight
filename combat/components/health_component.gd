class_name HealthComponent
extends Node

signal changed(current: int, maximum: int)
signal depleted
# Called when the node enters the scene tree for the first time.
@export var max_hp: int = 100
var hp: int
enum Grip {ONE_HANDED_SHIELD, TWO_HANDED}

func _ready() -> void:
	hp = max_hp
	#describe(Grip.TWO_HANDED)


func take_damage(amount: int) -> void:
	if hp <= 0:
		return
	hp = maxi(hp - amount, 0)
	changed.emit(hp, max_hp)
	if hp == 0:
		depleted.emit()

func describe(grip: Grip) -> void:
	match grip:
		Grip.ONE_HANDED_SHIELD:
			print("Sword or mace with a shield")
		Grip.TWO_HANDED:
			print("Longsword, no shield")

func reset() -> void:
	hp = max_hp
	changed.emit(hp, max_hp)


## Gives health back, up to the maximum.
func heal(amount: int) -> void:
	if hp <= 0 or amount <= 0:
		return
	hp = mini(hp + amount, max_hp)
	changed.emit(hp, max_hp)