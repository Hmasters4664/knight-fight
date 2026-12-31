class_name Pickup
extends StaticBody3D
## An item lying in the world.

@export var item: ItemData
@export var amount: int = 1

@onready var _use := $Use as Interactable
@onready var _mesh := $Mesh as MeshInstance3D


# Called when the node enters the scene tree for the first time. 
## Takes its name and colour from the item.
func _ready() -> void:
	_use.prompt = "Take %s" % item.display_name + (" (%d)" % amount if amount > 1 else "")
	_use.interacted.connect(_on_used)
	var tint := StandardMaterial3D.new()
	tint.albedo_color = item.color
	_mesh.material_override = tint





## Moves into the inventory. What doesn't fit stays here.
func _on_used(by: Combatant) -> void:
	var left := Inventory.of(by).add(item, amount)
	if left == amount:
		GameEvents.say("Inventory full.")
		return
	GameEvents.say("%s x%d" % [item.display_name, amount - left])
	GameEvents.add_fact(StringName("has:" + item.id))
	amount = left
	if amount == 0:
		queue_free()
