class_name ItemData
extends Resource
## One kind of item. Subclasses decide what using it does.

enum Category { SUPPLY, GEAR, POWER, OTHER }   # OTHER = keys and valuables: nothing to "use"

@export var id: StringName   ## unique; saves and quests use it
@export var display_name: String = "Item"
@export_multiline var description: String = ""
@export var category: Category = Category.SUPPLY
@export var icon: Texture2D
@export var color: Color = Color.WHITE   ## shown while there's no icon
@export_range(1, 999) var max_stack: int = 5

## Uses it. true = one is used up.
func use(_by: Combatant) -> bool:
	return false