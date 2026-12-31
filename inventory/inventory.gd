class_name Inventory
extends Node
## What the player carries, plus the quick slots. Knows nothing about the screen.

signal changed

const QUICK_SLOTS := 8

class Stack:
	var item: ItemData
	var count: int = 0

@export var capacity: int = 20
@export var starting_items: Array[ItemData] = []

var stacks: Array[Stack] = []
var quick: Array[ItemData] = []

@onready var body := get_parent() as Combatant

## Empties the quick slots and hands out the starting items.
func _ready() -> void:
	quick.resize(QUICK_SLOTS)
	for item in starting_items:
		add(item)

static func of(fighter: Node) -> Inventory:
	return fighter.get_node_or_null(^"Inventory")


## Uses a quick slot when its key was pressed.
func _physics_process(delta: float) -> void:
	var slot := body.intent.quick_slot
	if slot >=0 and quick[slot] != null and body.is_alive():
		use(quick[slot])

## Puts items in, filling started stacks first. Returns how many didn't fit.
func add(item: ItemData, count: int =1) -> int:
	for stack in stacks:
		if stack.item == item:
			var fits := mini(count, item.max_stack - stack.count)
			stack.count += fits
			count -= fits
	# If we got here, we need to create new stacks
	while count > 0 and stacks.size() < capacity:
		var stack := Stack.new()
		stack.item = item
		stack.count = mini(count, item.max_stack)
		stacks.append(stack)
		count -= stack.count

	_auto_assign(item)
	changed.emit()
	return count

## Takes items out. Takes nothing, and returns false, if there aren't enough.
func remove(item: ItemData, count: int = 1) -> bool:
	if count(item) < count:
		return false

	for k in range(stacks.size() - 1, -1, -1):
		if stacks[k].item == item:
			var taken := mini(count, stacks[k].count)
			stacks[k].count -= taken
			count -= taken
			if stacks[k].count == 0:
				stacks.remove_at(k)
			if count == 0:
				break

	changed.emit()
	return true


func count(item: ItemData) -> int:
	var total := 0
	for stack in stacks:
		if stack.item == item:
			total += stack.count
	return total


## Uses an item we carry, and removes it if it's used up.
func use(item: ItemData) -> void:
	if count(item) == 0:
		GameEvents.say("No %s left." % item.display_name.to_lower())
	elif item.use(body):
		remove(item, 1)

## Puts an item in a quick slot, and clears the slot it was in before.
func assign(slot: int, item: ItemData) -> void:
	var previous =  quick.find(item)
	if previous != -1:
		quick[previous] = null
	quick[slot] = item
	changed.emit()


## New usable items take the first free quick slot by themselves.
func _auto_assign(item: ItemData) -> void:
	var free := quick.find(null)
	if item.category != ItemData.Category.OTHER and not quick.has(item) and free != -1 and count(item) > 0:
		quick[free] = item

