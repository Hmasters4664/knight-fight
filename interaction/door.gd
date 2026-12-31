class_name Door
extends Node3D
## A hinged door. This node sits at the hinge; the panel is an AnimatableBody3D child.

@export var open_angle: float = 95.0
@export var open_time: float = 0.45
@export var locked: bool = false
@export var key: ItemData # opens the lock; empty = only unlock() does
@export var noise_radius: float = 3.0

var is_open := false
var _tween: Tween

@onready var _use := $Panel/Use as Interactable

## Listens to the panel's Interactable.
func _ready() -> void:
	_use.interacted.connect(_on_used)
	_update_prompt()

## The player pressed the key on it.
func _on_used(by: Combatant) -> void:
	if locked:
		var inventory := Inventory.of(by)
		if key == null or inventory == null or inventory.count(key) == 0:
			GameEvents.say("Locked." if key == null else "Locked. It needs the %s." % key.display_name.to_lower())
			return
		unlock()
		set_open(not is_open, by.global_position)
		
	set_open(not is_open, by.global_position)

## Swings open, away from whoever stands at `from`, or closes.
func set_open(on: bool, from: Vector3 = Vector3.INF) -> void:
	if on == is_open or (on and locked):
		return
	is_open = on
	# In front of the door (+Z side)? Then it must swing the other way.
	var side := 1.0 if from == Vector3.INF or to_local(from).z > 0.0 else -1.0
	var angle := deg_to_rad(open_angle) * side if on else 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property($Panel, "rotation:y", angle, open_time).set_trans(Tween.TRANS_SINE)
	GameEvents.make_noise(global_position, noise_radius, self)
	_update_prompt()

## Unlocks it for good. A lever or a key can call this.
func unlock() -> void:
	if locked:
		locked = false
		GameEvents.say("Something unlocks.")
		_update_prompt()

## Keeps the text on the screen honest.
func _update_prompt() -> void:
	_use.prompt = "Locked" if locked else ("Close" if is_open else "Open")