class_name Interactable
extends Node
## Makes its parent usable with the interact key. The parent needs a collision shape.

signal interacted(by: Combatant)

@export var prompt: String = "Use"
@export var hold_time: float = 0.0   ## seconds to hold the key; 0 = a tap
@export var fact: StringName         ## written to GameEvents when used, for quests
@export var enabled: bool = true

const META := &"interactable"

## Leaves a note on the parent, so a ray that hits it can find us.
func _ready() -> void:
	get_parent().set_meta(META, self)


## The interactable on this object, or null if there is none or it's switched off.
static func on(object: Object) -> Interactable:
	if object == null or not object.has_meta(META):
		return null
	var interactable := object.get_meta(META) as Interactable
	if interactable and  interactable.enabled:
		return interactable
	return null

## Called when the player uses it. Subclasses add what happens.
func interact(by: Combatant) -> void:
	if not enabled:
		return
	GameEvents.add_fact(fact)
	interacted.emit(by)