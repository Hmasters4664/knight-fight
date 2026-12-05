class_name HealthTest
extends Node

signal health_changed(current: int, maximum: int)
signal died
# Called when the node enters the scene tree for the first time.
@export var max_hp: int = 100
var hp: int
enum Grip {ONE_HANDED_SHIELD, TWO_HANDED}

func _ready() -> void:
	hp = max_hp
	describe(Grip.TWO_HANDED)


func take_damage(amount: int) -> void:
	if hp <= 0:
		return
	hp = maxi(hp - amount, 0)
	health_changed.emit(hp, max_hp)
	if hp == 0:
		died.emit()

func describe(grip: Grip) -> void:
	match grip:
		Grip.ONE_HANDED_SHIELD:
			print("Sword or mace with a shield")
		Grip.TWO_HANDED:
			print("Longsword, no shield")
